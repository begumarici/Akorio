//
//  AppCard.swift
//  Akorio
//

import SwiftUI

/// The v2 card: light surface, hairline border and a soft warm shadow.
private struct AppCardBackground: ViewModifier {
    var padding: CGFloat
    var radius: CGFloat

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: radius)
                    .fill(AppColor.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: radius)
                            .stroke(AppColor.stroke, lineWidth: 1)
                    )
                    .shadow(color: AppColor.brown.opacity(0.10), radius: 14, y: 6)
            )
    }
}

extension View {
    func appCard(
        padding: CGFloat = AppSpacing.md,
        radius: CGFloat = AppRadius.large
    ) -> some View {
        modifier(AppCardBackground(padding: padding, radius: radius))
    }
}
