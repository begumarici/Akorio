//
//  AppLayout.swift
//  Akorio
//

import SwiftUI

extension View {
    /// Caps a screen's content column at a comfortable reading width and
    /// centers it — on iPhone this is a no-op (screens are narrower than
    /// the cap), on iPad it stops cards and rows from stretching edge to
    /// edge across the full screen.
    func akorioContentWidth() -> some View {
        frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
    }

    /// Rounds the width down to a whole point. Part of the iOS 26 scroll fix:
    /// a fractional width lets a fitting page pan sideways.
    func akorioIntegralWidth() -> some View {
        modifier(AkorioIntegralWidthModifier())
    }
}

private struct AkorioIntegralWidthModifier: ViewModifier {
    @State private var width: CGFloat?

    func body(content: Content) -> some View {
        content
            .frame(width: width)
            .onGeometryChange(for: CGFloat.self) { proxy in
                floor(proxy.size.width)
            } action: { newValue in
                if width != newValue { width = newValue }
            }
    }
}
