//
//  Font+Akorio.swift
//  Akorio
//
//  Created by Begüm Arıcı on 26.07.2026.
//

import SwiftUI
import UIKit
import CoreText

/// Inter, bundled as one variable font file (`Fonts/Inter-Variable.ttf`,
/// SIL Open Font License, see `Fonts/OFL.txt`). It has a weight axis and an
/// optical-size axis, so a single file covers every weight the app uses.
enum AppFont {
    private static let fileName = "Inter-Variable"
    private static let postScriptName = "Inter-Regular"

    /// OpenType variation axis tags ("wght" and "opsz") as numbers.
    private static let weightAxis = 2003265652
    private static let opticalSizeAxis = 1869640570

    /// Call once at launch, before any text is drawn.
    static func registerAll() {
        guard let url = Bundle.main.url(forResource: fileName, withExtension: "ttf") else {
            assertionFailure("Missing bundled font \(fileName).ttf")
            return
        }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }

    /// Inter at the given size and weight, or the system font if Inter could
    /// not be loaded, so text never disappears.
    static func uiFont(size: CGFloat, weight: Font.Weight) -> UIFont {
        let variation: [Int: CGFloat] = [
            weightAxis: weight.interWeight,
            // Inter's optical sizes run from 14 to 32.
            opticalSizeAxis: min(max(size, 14), 32),
        ]
        let descriptor = UIFontDescriptor(fontAttributes: [
            .name: postScriptName,
            UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): variation,
        ])
        let font = UIFont(descriptor: descriptor, size: size)
        guard font.familyName == AppTypography.fontFamily else {
            return UIFont.systemFont(ofSize: size, weight: weight.uiKitWeight)
        }
        return font
    }
}

extension Font {
    /// Body/UI text: Inter, scaling with the user's Dynamic Type setting.
    static func akorio(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        let base = AppFont.uiFont(size: size, weight: weight)
        return Font(UIFontMetrics.default.scaledFont(for: base, maximumPointSize: size * 1.3))
    }

    /// `akorio`, fixed at its literal point size: used where the layout is
    /// drawn to an exact size (the tuner gauge and headstock).
    static func akorioFixed(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        Font(AppFont.uiFont(size: size, weight: weight))
    }
}

private extension Font.Weight {
    /// The value on Inter's weight axis (100–900).
    var interWeight: CGFloat {
        switch self {
        case .ultraLight: 200
        case .thin: 100
        case .light: 300
        case .medium: 500
        case .semibold: 600
        case .bold: 700
        case .heavy: 800
        case .black: 900
        default: 400
        }
    }

    var uiKitWeight: UIFont.Weight {
        switch self {
        case .black: .black
        case .heavy: .heavy
        case .bold: .bold
        case .semibold: .semibold
        case .medium: .medium
        case .light: .light
        case .thin: .thin
        case .ultraLight: .ultraLight
        default: .regular
        }
    }
}
