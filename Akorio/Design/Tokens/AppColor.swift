//
//  AppColor.swift
//  Akorio
//

import SwiftUI
import UIKit

/// The v2 palette. Every color has a light and a dark value so dark mode can
/// be filled in later by editing only the `dark:` arguments; for now both
/// appearances use the same value.
///
/// Values marked "estimated" were read off the design mockups, not given by
/// the designer, and should be checked against the source files.
enum AppColor {
    // MARK: Brand
    /// The brand orange.
    static let accent = Color(light: 0xDB6820, dark: 0xDB6820)
    /// Lighter end of the orange button gradient. (estimated)
    static let accentLight = Color(light: 0xF08A3C, dark: 0xF08A3C)
    /// Pressed state of orange controls. (estimated)
    static let accentPressed = Color(light: 0xB8531A, dark: 0xB8531A)
    /// Orange for small text on light backgrounds. The brand orange is too
    /// light there (about 3:1 contrast); this one reaches 4.5:1. (estimated)
    static let accentText = Color(light: 0xA5470F, dark: 0xA5470F)
    /// Orange tint behind icons and chips. (estimated)
    static let accentSoft = Color(light: 0xFBE3D3, dark: 0xFBE3D3)

    // MARK: Backgrounds (estimated)
    static let background = Color(light: 0xF9EEE8, dark: 0xF9EEE8)
    /// Darker end of the screen background gradient.
    static let backgroundDeep = Color(light: 0xF7E6DC, dark: 0xF7E6DC)
    /// Cards and the tab bar.
    static let surface = Color(light: 0xFCF2EC, dark: 0xFCF2EC)
    /// Inactive tiles, empty progress bars and week-day pills.
    static let track = Color(light: 0xEED9CE, dark: 0xEED9CE)
    /// Hairline borders around cards.
    static let stroke = Color(light: 0xEBD5CA, dark: 0xEBD5CA)

    // MARK: Text (estimated)
    static let textPrimary = Color(light: 0x1F1612, dark: 0x1F1612)
    static let textSecondary = Color(light: 0x6B5A52, dark: 0x6B5A52)
    static let textTertiary = Color(light: 0x9A8A82, dark: 0x9A8A82)
    static let textOnAccent = Color(light: 0xFFFFFF, dark: 0xFFFFFF)

    // MARK: Icon tiles (estimated)
    /// The dark brown tile used for the rhythm icon.
    static let brown = Color(light: 0x8A4B24, dark: 0x8A4B24)

    // MARK: Status (estimated)
    static let success = Color(light: 0x3E9A2B, dark: 0x3E9A2B)
    static let warning = Color(light: 0xE89A1F, dark: 0xE89A1F)
    static let danger = Color(light: 0xD02B20, dark: 0xD02B20)
}

extension Color {
    /// A color with separate values for light and dark appearance.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255.0,
            green: CGFloat((hex >> 8) & 0xFF) / 255.0,
            blue: CGFloat(hex & 0xFF) / 255.0,
            alpha: 1
        )
    }
}

enum AppGradient {
    /// The orange used for primary buttons, hero cards and icon tiles.
    static let accent = LinearGradient(
        colors: [AppColor.accentLight, AppColor.accent],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// The dark brown used for the strongest icon tile.
    static let brown = LinearGradient(
        colors: [AppColor.brown.opacity(0.85), AppColor.brown],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}
