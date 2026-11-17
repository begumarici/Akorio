//
//  AppNavHeader.swift
//  Akorio
//

import SwiftUI

/// Back button + screen title with the orange accent bar from the v2 mockups.
struct AppNavHeader: View {
    let title: String
    let onBack: () -> Void

    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
            }
            .buttonStyle(AppIconButtonStyle())
            .accessibilityLabel("Geri")

            HStack(spacing: AppSpacing.xs) {
                Capsule()
                    .fill(AppColor.accent)
                    .frame(width: 4, height: 26)
                    .accessibilityHidden(true)

                Text(title)
                    .font(.akorio(AppTypography.Size.title, .bold))
                    .foregroundColor(AppColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
            }
        }
    }
}
