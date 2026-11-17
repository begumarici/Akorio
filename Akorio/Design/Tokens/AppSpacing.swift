//
//  AppSpacing.swift
//  Akorio
//

import CoreGraphics

/// Spacing and corner radii for the v2 design. Estimated from the mockups.
enum AppSpacing {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let sm: CGFloat = 12
    static let md: CGFloat = 16
    static let lg: CGFloat = 20
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32

    /// Space between the screen edge and content.
    static let screenMargin: CGFloat = 20
}

enum AppRadius {
    static let small: CGFloat = 12
    static let medium: CGFloat = 16
    /// Cards.
    static let large: CGFloat = 24
    static let extraLarge: CGFloat = 32
    /// Fully rounded ends, for buttons and pills.
    static let pill: CGFloat = 999
}
