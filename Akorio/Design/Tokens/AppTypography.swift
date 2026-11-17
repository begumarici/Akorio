//
//  AppTypography.swift
//  Akorio
//

import CoreGraphics

/// The v2 type scale: one family, a few sizes. The sizes are estimated from
/// the mockups. Loading the Inter font files and turning these into `Font`
/// values comes in a later step.
enum AppTypography {
    static let fontFamily = "Inter"

    enum Size {
        /// Screen titles such as "Pratikler".
        static let largeTitle: CGFloat = 30
        /// Card titles and section headings.
        static let title: CGFloat = 24
        static let headline: CGFloat = 17
        static let body: CGFloat = 15
        /// Descriptions under card titles.
        static let callout: CGFloat = 13
        /// Tab bar labels and small captions.
        static let caption: CGFloat = 11
    }
}
