import Foundation
import QuickLookThumbnailing
import CoreGraphics
import ImageIO

/// Generates Finder thumbnails for `.3mf` files from their embedded preview PNG.
@objc(ThumbnailProvider)
final class ThumbnailProvider: QLThumbnailProvider {

    override func provideThumbnail(
        for request: QLFileThumbnailRequest,
        _ handler: @escaping (QLThumbnailReply?, Error?) -> Void
    ) {
        guard let png = ThreeMFThumbnail.previewPNG(at: request.fileURL),
              let source = CGImageSourceCreateWithData(png as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            handler(nil, nil)
            return
        }

        let imageSize = CGSize(width: image.width, height: image.height)
        let maxSize = request.maximumSize
        let scale = request.scale
        // Fit within the requested maximum (in points), preserving aspect ratio.
        let fit = min(maxSize.width / imageSize.width, maxSize.height / imageSize.height)
        let target = CGSize(width: max(1, imageSize.width * fit),
                            height: max(1, imageSize.height * fit))

        let reply = QLThumbnailReply(contextSize: target) { (ctx: CGContext) -> Bool in
            ctx.interpolationQuality = .high
            // The reply context's user space is in pixels (contextSize * scale),
            // so draw at the pixel size to fill it completely.
            ctx.draw(image, in: CGRect(origin: .zero,
                                       size: CGSize(width: target.width * scale,
                                                    height: target.height * scale)))
            return true
        }
        handler(reply, nil)
    }
}
