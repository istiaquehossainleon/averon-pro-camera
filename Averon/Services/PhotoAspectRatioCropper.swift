import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers
import UIKit

struct PhotoAspectRatioCropper {
    func croppedPhotoData(
        _ photoData: Data,
        format: PhotoCaptureFormat,
        aspectRatio: CameraAspectRatio
    ) -> Data {
        let sourceProperties = imageProperties(from: photoData)

        guard !format.isRawFormat,
              let image = UIImage(data: photoData),
              let normalizedImage = image.normalizedForCropping(),
              let cgImage = normalizedImage.cgImage else {
            return photoData
        }

        let imageSize = CGSize(width: cgImage.width, height: cgImage.height)
        let cropRectangle = centeredCropRectangle(
            in: imageSize,
            targetRatio: aspectRatio.targetRatio(for: imageSize)
        )

        guard cropRectangle.width < imageSize.width || cropRectangle.height < imageSize.height else {
            return photoData
        }

        guard let croppedImage = cgImage.cropping(to: cropRectangle) else {
            return photoData
        }

        let opaqueImage = croppedImage.removingAlphaForOpaquePhotoExport() ?? croppedImage
        return encodedPhotoData(
            from: opaqueImage,
            format: format,
            sourceProperties: sourceProperties
        ) ?? photoData
    }
}

private extension PhotoAspectRatioCropper {
    func imageProperties(from photoData: Data) -> [CFString: Any] {
        guard let imageSource = CGImageSourceCreateWithData(photoData as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(imageSource, 0, nil) as? [CFString: Any] else {
            return [:]
        }

        return properties
    }

    func centeredCropRectangle(
        in imageSize: CGSize,
        targetRatio: CGFloat
    ) -> CGRect {
        let imageRatio = imageSize.width / imageSize.height
        let cropSize: CGSize

        if imageRatio > targetRatio {
            let width = imageSize.height * targetRatio
            cropSize = CGSize(width: width, height: imageSize.height)
        } else {
            let height = imageSize.width / targetRatio
            cropSize = CGSize(width: imageSize.width, height: height)
        }

        let origin = CGPoint(
            x: (imageSize.width - cropSize.width) / 2,
            y: (imageSize.height - cropSize.height) / 2
        )

        return CGRect(origin: origin, size: cropSize).integral
    }

    func encodedPhotoData(
        from image: CGImage,
        format: PhotoCaptureFormat,
        sourceProperties: [CFString: Any]
    ) -> Data? {
        let data = NSMutableData()
        let typeIdentifier = format == .heif ? UTType.heic.identifier : UTType.jpeg.identifier

        guard let destination = CGImageDestinationCreateWithData(
            data,
            typeIdentifier as CFString,
            1,
            nil
        ) else {
            return nil
        }

        let options = exportProperties(
            from: sourceProperties,
            image: image
        )

        CGImageDestinationAddImage(destination, image, options as CFDictionary)

        guard CGImageDestinationFinalize(destination) else {
            return nil
        }

        return data as Data
    }

    func exportProperties(
        from sourceProperties: [CFString: Any],
        image: CGImage
    ) -> [CFString: Any] {
        var properties = sourceProperties

        properties[kCGImageDestinationLossyCompressionQuality] = 0.95
        properties[kCGImagePropertyOrientation] = CGImagePropertyOrientation.up.rawValue
        properties[kCGImagePropertyPixelWidth] = image.width
        properties[kCGImagePropertyPixelHeight] = image.height

        if var tiffDictionary = properties[kCGImagePropertyTIFFDictionary] as? [CFString: Any] {
            tiffDictionary[kCGImagePropertyTIFFOrientation] = CGImagePropertyOrientation.up.rawValue
            properties[kCGImagePropertyTIFFDictionary] = tiffDictionary
        }

        if var exifDictionary = properties[kCGImagePropertyExifDictionary] as? [CFString: Any] {
            exifDictionary[kCGImagePropertyExifPixelXDimension] = image.width
            exifDictionary[kCGImagePropertyExifPixelYDimension] = image.height
            properties[kCGImagePropertyExifDictionary] = exifDictionary
        }

        return properties
    }
}

private extension UIImage {
    func normalizedForCropping() -> UIImage? {
        guard imageOrientation != .up else {
            return self
        }

        let rendererFormat = UIGraphicsImageRendererFormat.default()
        rendererFormat.scale = scale
        rendererFormat.opaque = true

        let renderer = UIGraphicsImageRenderer(size: size, format: rendererFormat)

        return renderer.image { _ in
            draw(in: CGRect(origin: .zero, size: size))
        }
    }
}

private extension CGImage {
    var containsAlpha: Bool {
        switch alphaInfo {
        case .first, .last, .premultipliedFirst, .premultipliedLast:
            return true
        case .none, .noneSkipFirst, .noneSkipLast, .alphaOnly:
            return false
        @unknown default:
            return true
        }
    }

    func removingAlphaForOpaquePhotoExport() -> CGImage? {
        guard containsAlpha else {
            return self
        }

        let destinationColorSpace = colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo.byteOrder32Big.union(
            CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue)
        )

        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: destinationColorSpace,
            bitmapInfo: bitmapInfo.rawValue
        ) else {
            return nil
        }

        context.interpolationQuality = .high
        context.setFillColor(CGColor(gray: 0, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.draw(self, in: CGRect(x: 0, y: 0, width: width, height: height))
        return context.makeImage()
    }
}
