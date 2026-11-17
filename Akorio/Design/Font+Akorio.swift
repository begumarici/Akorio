//
//  Font+Akorio.swift
//  Akorio
//
//  Created by Begüm Arıcı on 26.07.2026.
//

import SwiftUI
import UIKit

extension Font {
    /// Body/UI text — Apple's system font (San Francisco), scaling with the
    /// user's Dynamic Type setting.
    static func akorio(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        let base = UIFont.systemFont(ofSize: size, weight: weight.uiKitWeight)
        return Font(UIFontMetrics.default.scaledFont(for: base, maximumPointSize: size * 1.3))
    }

    /// `akorio`, fixed at its literal point size: used where the layout is
    /// drawn to an exact size (the tuner gauge and headstock).
    static func akorioFixed(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }
}

private extension Font.Weight {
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
