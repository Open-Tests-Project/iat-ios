//
//  PictureDecoder.swift
//  iat
//
//  Turns the picture files of a test into pictures that can be drawn. A
//  picture is decoded when its file is imported, to know that this device
//  can draw it, and again before a session's first block, so that no trial
//  waits for it: the onset time of a trial must not include decoding.
//

import IATCore
import ImageIO
import UIKit

enum PictureDecoder {
    /// The side of the square a picture is shown in, in points, before the
    /// enlargement of the iPad. Every picture is shown whole in that square,
    /// with its proportions kept.
    static let side: CGFloat = 220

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

extension TestDefinition {
    /// What to say for a stimulus: the word, or the picture's description in
    /// the language, or failing that its name.
    func spokenText(for stimulus: String, language: String) -> String {
        guard let picture = picture(named: stimulus) else { return stimulus }
        let description = picture.description?[language] ?? picture.description?[defaultLanguage] ?? ""
        return description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? stimulus : description
    }
}
