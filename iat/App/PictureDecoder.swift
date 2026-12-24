//
//  PictureDecoder.swift
//  iat
//
//  Turns the picture files of a test into pictures that can be drawn. A
//  picture is decoded when its file is imported, to know that this device
//  can draw it, and again before a session's first block, so that no trial
//  waits for it: the onset time of a trial must not include decoding.
//  PictureMaker goes the other way, for the editor: from any picture the
//  device can read to a file small enough for a test.
//

import IATCore
import ImageIO
import UIKit

enum PictureDecoder {
    /// The side of the square a picture is shown in, in points, before the
    /// enlargement of the iPad. Every picture is shown whole in that square,
    /// with its proportions kept.
    static let side: CGFloat = Design.size(.picture)

    /// Whether this device can draw a picture file.
    static func canShow(_ file: Data) -> Bool {
        image(from: file, maxPixels: 64) != nil
    }

    /// The picture, decoded now and no larger than `maxPixels` on its longer side.
    static func image(from file: Data, maxPixels: Int) -> UIImage? {
        let lazily = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithData(file as CFData, lazily) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixels,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return UIImage(cgImage: image)
    }

    /// The pictures of a test by name, decoded for a square of `side` points.
    static func images(of definition: TestDefinition, side: CGFloat, displayScale: CGFloat) -> [String: UIImage] {
        let pixels = Int((side * displayScale).rounded(.up))
        var images: [String: UIImage] = [:]
        for (name, picture) in definition.pictures ?? [:] {
            guard let file = picture.bytes else { continue }
            images[name] = image(from: file, maxPixels: pixels)
        }
        return images
    }
}

/// Makes the file of a picture someone picked fit a test file.
enum PictureMaker {
    /// The longer side of a picture made here, in pixels: as many as the
    /// largest square a picture is shown in has, and what the format advises.
    static let maxPixels = 720

    /// The file to keep for a picked picture: a PNG or a JPEG no larger than
    /// a picture of a test may be, at most `maxPixels` on its longer side,
    /// upright, in sRGB, and without what a camera writes into a file (the
    /// place, the device, the time). nil when the device cannot read the picture.
    ///
    /// A picture with transparency and a drawing stay PNG; a photo becomes a
    /// JPEG, also when it came as a PNG, which would weigh many times more.
    static func file(from data: Data, maxPixels: Int = maxPixels,
                     maxBytes: Int = TestDefinition.Picture.maxBytes) -> Data? {
        let lazily = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithData(data as CFData, lazily),
              CGImageSourceGetCount(source) > 0 else { return nil }
        let cameAsPNG = TestDefinition.Picture.type(of: data) == TestDefinition.Picture.png
        var side = maxPixels
        while side >= 32 {
            guard let image = plainImage(of: source, maxPixels: side) else { return nil }
            let jpeg = image.isOpaque ? encoded(image.cgImage, as: "public.jpeg") : nil
            if cameAsPNG || !image.isOpaque, let png = encoded(image.cgImage, as: "public.png"), png.count <= maxBytes {
                // A photo saved as a PNG weighs several times its JPEG; a drawing does not.
                if jpeg.map({ png.count <= 3 * $0.count }) ?? true { return png }
            }
            if let jpeg, jpeg.count <= maxBytes { return jpeg }
            side = side * 3 / 4
        }
        return nil
    }

    /// The picture upright, no larger than asked, with 8 bits a colour in sRGB.
    private static func plainImage(of source: CGImageSource, maxPixels: Int) -> (cgImage: CGImage, isOpaque: Bool)? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixels,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
              let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let isOpaque = [.none, .noneSkipFirst, .noneSkipLast].contains(image.alphaInfo)
        let alpha: CGImageAlphaInfo = isOpaque ? .noneSkipLast : .premultipliedLast
        guard let context = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8,
                                      bytesPerRow: 0, space: space, bitmapInfo: alpha.rawValue) else { return nil }
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return context.makeImage().map { ($0, isOpaque) }
    }

    private static func encoded(_ image: CGImage, as type: String) -> Data? {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, type as CFString, 1, nil) else { return nil }
        let quality = [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary
        CGImageDestinationAddImage(destination, image, quality)
        return CGImageDestinationFinalize(destination) ? data as Data : nil
    }

    /// The size of a picture file in pixels, as it is drawn; nil when it cannot be read.
    static func pixelSize(of file: Data) -> (width: Int, height: Int)? {
        guard let source = CGImageSourceCreateWithData(file as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int else { return nil }
        let turned = (properties[kCGImagePropertyOrientation] as? Int).map { $0 >= 5 } ?? false
        return turned ? (height, width) : (width, height)
    }
}

extension TestDefinition {
    /// What to say for a stimulus: the word, or the picture's description in
    /// the language, or failing that its name.
    func spokenText(for stimulus: String, language: String) -> String {
        guard let picture = picture(named: stimulus) else { return stimulus }
        let description = picture.description?[language] ?? picture.description?[defaultLanguage] ?? ""
        return description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? stimulus : description
    }
}
