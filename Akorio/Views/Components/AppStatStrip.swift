//
//  AppStatStrip.swift
//  Akorio
//

import SwiftUI

struct AppStat {
    let icon: String
    let value: String
    let title: String
}

/// A row of figures in one card, separated by hairline dividers: a small
/// icon, a big number and a label under it. Used for the home progress,
/// the practice header and the practice summary.
struct AppStatStrip: View {
    let stats: [AppStat]

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(Array(stats.enumerated()), id: \.offset) { index, stat in
                if index > 0 {
                    Rectangle()
                        .fill(AppColor.stroke)
                        .frame(width: 1, height: 56)
                }

                column(stat)
            }
        }
        .appCard(padding: AppSpacing.md, radius: AppRadius.large)
    }

    /// Icon on top, then the figure, then the label, which may wrap to two
    /// lines instead of being squeezed beside its icon.
    private func column(_ stat: AppStat) -> some View {
        VStack(spacing: 4) {
            Image(systemName: stat.icon)
                .font(.akorio(14, .semibold))
                .foregroundColor(AppColor.accent)
                .accessibilityHidden(true)

            Text(stat.value)
                .font(.akorio(22, .bold))
                .foregroundColor(AppColor.textPrimary)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text(stat.title)
                .font(.akorio(12))
                .foregroundColor(AppColor.textSecondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .top)
        .accessibilityElement(children: .combine)
    }
}
