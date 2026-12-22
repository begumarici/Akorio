//
//  HubEntryCard.swift
//  Akorio
//

import SwiftUI

/// A large row that leads from a tab's root to one of its sections.
struct HubEntryCard: View {
    let icon: String
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.akorio(22, .semibold))
                    .foregroundColor(AppColor.textOnAccent)
                    .frame(width: 56, height: 56)
                    .background(
                        RoundedRectangle(cornerRadius: AppRadius.medium)
                            .fill(AppGradient.accent)
                    )
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.akorio(16, .semibold))
                        .foregroundColor(AppColor.textPrimary)
                    Text(subtitle)
                        .font(.akorio(13))
                        .foregroundColor(AppColor.textSecondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "chevron.right")
                    .font(.akorio(14, .semibold))
                    .foregroundColor(AppColor.textTertiary)
                    .accessibilityHidden(true)
            }
            .appCard()
        }
        .buttonStyle(AppPressableCardStyle())
    }
}
