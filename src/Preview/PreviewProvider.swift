import Foundation
import QuickLookUI
import UniformTypeIdentifiers

/// Provides the spacebar Quick Look preview for `.3mf` files: the embedded PNG,
/// served full-size as image data.
@objc(PreviewProvider)
final class PreviewProvider: QLPreviewProvider, QLPreviewingController {

    func providePreview(for request: QLFilePreviewRequest) async throws -> QLPreviewReply {
        guard let png = ThreeMFThumbnail.previewPNG(at: request.fileURL) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let reply = QLPreviewReply(dataOfContentType: .png,
                                   contentSize: CGSize(width: 680, height: 680)) { _ in
            return png
        }
        return reply
    }
}
