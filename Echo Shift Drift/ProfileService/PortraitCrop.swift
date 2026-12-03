import ImageIO
import UIKit

enum PortraitCrop {
    static func decode(_ data: Data) throws -> UIImage {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
            let image = CGImageSourceCreateThumbnailAtIndex(
                source, 0,
                [
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceThumbnailMaxPixelSize: 2048,
                    kCGImageSourceCreateThumbnailWithTransform: true,
                ] as CFDictionary)
        else { throw CocoaError(.fileReadCorruptFile) }
        return UIImage(cgImage: image)
    }
    static func clamp(_ offset: CGSize, image: UIImage, side: CGFloat, zoom: CGFloat) -> CGSize {
        let scale = side / min(image.size.width, image.size.height) * zoom
        let dx = max(0, (image.size.width * scale - side) / 2)
        let dy = max(0, (image.size.height * scale - side) / 2)
        return CGSize(width: min(dx, max(-dx, offset.width)), height: min(dy, max(-dy, offset.height)))
    }
    static func render(_ image: UIImage, side: CGFloat, zoom: CGFloat, offset: CGSize) -> UIImage {
        let scale = 512 / min(image.size.width, image.size.height) * zoom
        let width = image.size.width * scale
        let height = image.size.height * scale
        let offset = clamp(offset, image: image, side: side, zoom: zoom)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: CGSize(width: 512, height: 512), format: format).image { context in
            UIColor.black.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 512, height: 512))
            image.draw(
                in: CGRect(
                    x: (512 - width) / 2 + offset.width * 512 / side,
                    y: (512 - height) / 2 + offset.height * 512 / side, width: width, height: height))
        }
    }
}
