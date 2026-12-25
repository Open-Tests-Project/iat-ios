//
//  Design.swift
//  iat
//

import IATCore
import SwiftUI
import UIKit

/// The project's colours and sizes by role, as SwiftUI and UIKit take them.
/// The values are those of the shared design tokens, which IATCore reads:
/// no screen of the app writes a colour of its own. The app's accent, the
/// IAT's own colour in the project's family, is a colour of the asset
/// catalogue, where the system looks for it; a test holds it to the tokens.
enum Design {
    private static let tokens = DesignTokens.bundled

    /// The app's accent as the tokens give it, which the catalogue repeats.
    static let accent: UIColor = {
        let light = UIColor(tokens.accent(of: .iat, dark: false))
        let dark = UIColor(tokens.accent(of: .iat, dark: true))
        return UIColor { $0.userInterfaceStyle == .dark ? dark : light }
    }()

    /// The accent under a mark the system draws in white, such as the tick
    /// of a sheet's confirming button: the light screen's accent on every
    /// device, because white is lost on the dark screen's lighter one.
    static let accentUnderWhite = UIColor(tokens.accent(of: .iat, dark: false))

    /// A colour of the trial screen, the same on every device.
    static func instrument(_ role: DesignTokens.Instrument) -> UIColor {
        UIColor(tokens.colour(role))
    }

    /// A colour of what is around the trial screen, which follows the device.
    static func interface(_ role: DesignTokens.Interface) -> UIColor {
        let light = UIColor(tokens.colour(role, dark: false))
        let dark = UIColor(tokens.colour(role, dark: true))
        return UIColor { $0.userInterfaceStyle == .dark ? dark : light }
    }

    /// The three bands of the project's picture, from the top: the project's
    /// maroon, the white band and the navy. The same on every device.
    static let projectMark: (top: UIColor, band: UIColor, ground: UIColor) =
        (UIColor(tokens.mark(of: .hub)), UIColor(tokens.colour(DesignTokens.Mark.band)),
         UIColor(tokens.colour(DesignTokens.Mark.ground)))

    /// A size of the trial screen in points, before the system's text size.
    static func size(_ role: DesignTokens.Size) -> CGFloat {
        tokens.size(role)
    }
}

private extension UIColor {
    convenience init(_ colour: DesignTokens.Colour) {
        self.init(red: colour.red, green: colour.green, blue: colour.blue, alpha: colour.alpha)
    }
}

extension ShapeStyle where Self == Color {
    static func instrument(_ role: DesignTokens.Instrument) -> Color { Color(uiColor: Design.instrument(role)) }
    static func interface(_ role: DesignTokens.Interface) -> Color { Color(uiColor: Design.interface(role)) }
}
