//
//  AppButtonStyles.swift
//  Akorio
//

import SwiftUI

/// Fixed-size round icon button on a light surface: header actions such as
/// saved sets and settings.
struct AppIconButtonStyle: ButtonStyle {
    /// 44 pt is Apple's minimum comfortable touch target.
    var size: CGFloat = 44

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.akorio(16, .medium))
            .foregroundColor(AppColor.accent)
            .frame(width: size, height: size)
            .background(
                Circle()
                    .fill(AppColor.surface)
                    .overlay(Circle().stroke(AppColor.stroke, lineWidth: 1))
                    .shadow(color: AppColor.brown.opacity(0.08), radius: 8, y: 3)
            )
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Full-width orange call to action ("Devam Et", "Başlat").
struct AppPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.akorio(AppTypography.Size.headline, .semibold))
            .foregroundColor(AppColor.textOnAccent)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(
                Capsule()
                    .fill(AppGradient.accent)
                    .opacity(configuration.isPressed ? 0.85 : 1)
            )
            .shadow(color: AppColor.accent.opacity(0.30), radius: 10, y: 5)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Light capsule for secondary actions ("Hepsini Seç", "Kaydet").
struct AppSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.akorio(AppTypography.Size.callout, .semibold))
            .foregroundColor(AppColor.accentText)
            .padding(.horizontal, AppSpacing.md)
            .frame(minHeight: 44)
            .background(
                Capsule()
                    .fill(configuration.isPressed ? AppColor.accentSoft : AppColor.surface)
                    .overlay(Capsule().stroke(AppColor.stroke, lineWidth: 1))
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Small orange call to action inside a card, e.g. "Devam Et".
struct AppAccentPill: View {
    let title: LocalizedStringKey
    var systemImage: String?

    var body: some View {
        HStack(spacing: 6) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.akorio(12, .bold))
            }
            Text(title)
                .font(.akorio(14, .semibold))
        }
        .foregroundColor(AppColor.textOnAccent)
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(Capsule().fill(AppGradient.accent))
        .shadow(color: AppColor.accent.opacity(0.30), radius: 8, y: 4)
    }
}

/// For card-shaped tappable rows (level rows, saved sets, chord cards):
/// a gentle press-down scale instead of the default opacity flash.
struct AppPressableCardStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}
