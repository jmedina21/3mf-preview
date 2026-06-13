import Foundation
import Compression

/// Extracts the best embedded preview PNG from a `.3mf` file.
///
/// `.3mf` files are OPC (zip) archives. Bambu Studio / MakerWorld files embed
/// rendered preview images. We pull the nicest one out without any external
/// dependency — app extensions are sandboxed and can't shell out to `unzip`.
enum ThreeMFThumbnail {

    /// Candidate entry names, best first.
    static let candidates = [
        "Auxiliaries/.thumbnails/thumbnail_middle.png",
        "Auxiliaries/.thumbnails/thumbnail_3mf.png",
        "Auxiliaries/.thumbnails/thumbnail_small.png",
        "Metadata/thumbnail.png",
        "Metadata/plate_1.png",
    ]

    /// Returns the raw PNG bytes of the best embedded preview, or nil.
    static func previewPNG(at url: URL) -> Data? {
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe) else {
            return nil
        }
        guard let entries = MiniZip.readCentralDirectory(data) else { return nil }
        let byName = Dictionary(entries.map { ($0.name, $0) }, uniquingKeysWith: { a, _ in a })
        for name in candidates {
            if let entry = byName[name], let png = MiniZip.extract(entry, from: data) {
                return png
            }
        }
        // Fallback: any PNG under Metadata/ or .thumbnails/, largest first.
        let pngs = entries
            .filter { $0.name.lowercased().hasSuffix(".png") }
            .sorted { $0.uncompressedSize > $1.uncompressedSize }
        for entry in pngs {
            if let png = MiniZip.extract(entry, from: data) { return png }
        }
        return nil
    }
}

/// A minimal read-only zip parser sufficient for `.3mf` archives.
/// Handles stored (method 0) and deflated (method 8) entries. No ZIP64.
enum MiniZip {

    struct Entry {
        let name: String
        let method: UInt16
        let compressedSize: Int
        let uncompressedSize: Int
        let localHeaderOffset: Int
    }

    private static func u16(_ d: Data, _ o: Int) -> UInt16 {
        UInt16(d[d.startIndex + o]) | (UInt16(d[d.startIndex + o + 1]) << 8)
    }
    private static func u32(_ d: Data, _ o: Int) -> UInt32 {
        UInt32(d[d.startIndex + o]) | (UInt32(d[d.startIndex + o + 1]) << 8)
            | (UInt32(d[d.startIndex + o + 2]) << 16) | (UInt32(d[d.startIndex + o + 3]) << 24)
    }

    /// Parse the End Of Central Directory record and walk the central directory.
    static func readCentralDirectory(_ data: Data) -> [Entry]? {
        let n = data.count
        guard n >= 22 else { return nil }
        // EOCD signature 0x06054b50, scan backwards (comment may follow, up to 64KB).
        let minStart = max(0, n - 22 - 65_536)
        var eocd = -1
        var i = n - 22
        while i >= minStart {
            if u32(data, i) == 0x0605_4b50 { eocd = i; break }
            i -= 1
        }
        guard eocd >= 0 else { return nil }

        let count = Int(u16(data, eocd + 10))
        let cdOffset = Int(u32(data, eocd + 16))
        guard cdOffset >= 0, cdOffset < n else { return nil }

        var entries: [Entry] = []
        entries.reserveCapacity(count)
        var p = cdOffset
        while entries.count < count, p + 46 <= n {
            guard u32(data, p) == 0x0201_4b50 else { break }   // central file header
            let method = u16(data, p + 10)
            let compSize = Int(u32(data, p + 20))
            let uncompSize = Int(u32(data, p + 24))
            let nameLen = Int(u16(data, p + 28))
            let extraLen = Int(u16(data, p + 30))
            let commentLen = Int(u16(data, p + 32))
            let localOffset = Int(u32(data, p + 42))
            let nameStart = data.startIndex + p + 46
            guard nameStart + nameLen <= data.endIndex else { break }
            let name = String(decoding: data[nameStart..<nameStart + nameLen], as: UTF8.self)
            entries.append(Entry(name: name, method: method, compressedSize: compSize,
                                 uncompressedSize: uncompSize, localHeaderOffset: localOffset))
            p += 46 + nameLen + extraLen + commentLen
        }
        return entries
    }

    /// Read and (if needed) inflate one entry's bytes.
    static func extract(_ entry: Entry, from data: Data) -> Data? {
        let n = data.count
        let lo = entry.localHeaderOffset
        guard lo >= 0, lo + 30 <= n, u32(data, lo) == 0x0403_4b50 else { return nil }
        // Local header name/extra lengths can differ from the central directory.
        let nameLen = Int(u16(data, lo + 26))
        let extraLen = Int(u16(data, lo + 28))
        let dataStart = lo + 30 + nameLen + extraLen
        guard dataStart + entry.compressedSize <= n else { return nil }
        let start = data.startIndex + dataStart
        let comp = data[start..<start + entry.compressedSize]

        switch entry.method {
        case 0:   // stored
            return Data(comp)
        case 8:   // deflate (raw, no zlib header) — Apple's COMPRESSION_ZLIB
            return inflate(Data(comp), expectedSize: entry.uncompressedSize)
        default:
            return nil
        }
    }

    private static func inflate(_ comp: Data, expectedSize: Int) -> Data? {
        guard expectedSize > 0 else { return nil }
        var out = Data(count: expectedSize)
        let produced = out.withUnsafeMutableBytes { dst -> Int in
            comp.withUnsafeBytes { src in
                compression_decode_buffer(
                    dst.bindMemory(to: UInt8.self).baseAddress!, expectedSize,
                    src.bindMemory(to: UInt8.self).baseAddress!, comp.count,
                    nil, COMPRESSION_ZLIB)
            }
        }
        guard produced == expectedSize else { return nil }
        return out
    }
}
