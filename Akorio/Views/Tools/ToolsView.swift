//
//  ToolsView.swift
//  Akorio
//
//  Created by Begüm Arıcı on 29.11.2026.
//

import SwiftUI

/// Root of the Tools tab: small utilities that support practice.
struct ToolsView: View {
    let viewModel: AppViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header

                VStack(spacing: 14) {
                    ToolCard(
                        icon: "tuningfork",
                        title: "Akort Aleti",
                        subtitle: "Gitarının akordunu hızlı ve doğru şekilde yap."
                    ) {
                        viewModel.router.goToTuner()
                    }

                    ToolCard(
                        icon: "metronome.fill",
                        title: "Metronom",
                        subtitle: "Ritim ve tempo kontrolünü kolayca sağla."
                    ) {
                        viewModel.router.goToMetronome()
                    }

                    ToolCard(
                        icon: "waveform.path",
                        title: "Ritim Metronomu",
                        subtitle: "Bir ritim kalıbı seç, istediğin tempoda eşlik etsin."
                    ) {
                        viewModel.router.goToRhythmPlayer()
                    }
                }
            }
            .padding(20)
            .akorioContentWidth()
        }
        .scrollBounceBehavior(.basedOnSize, axes: [.vertical, .horizontal])
        .akorioIntegralWidth()
    }

    private var header: some View {
        HStack(alignment: .top, spacing: AppSpacing.xs) {
            Capsule()
                .fill(AppColor.accent)
                .frame(width: 4)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text("Araçlar")
                    .font(.akorio(28, .bold))
                    .foregroundColor(AppColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("Pratiğini destekleyen araçlar.")
                    .font(.akorio(14))
                    .foregroundColor(AppColor.textSecondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct ToolCard: View {
    let icon: String
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.akorio(40, .regular))
                    .foregroundColor(AppColor.accent)
                    .frame(width: 84, height: 84)
                    .background(
                        RoundedRectangle(cornerRadius: AppRadius.medium)
                            .fill(AppColor.accentSoft)
                    )
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 6) {
                    Text(title)
                        .font(.akorio(20, .bold))
                        .foregroundColor(AppColor.textPrimary)

                    Text(subtitle)
                        .font(.akorio(14))
                        .foregroundColor(AppColor.textSecondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "chevron.right")
                    .font(.akorio(13, .bold))
                    .foregroundColor(AppColor.textOnAccent)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(AppGradient.accent))
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, minHeight: 124)
            .appCard()
        }
        .buttonStyle(AppPressableCardStyle())
    }
}

#Preview {
    ZStack {
        AppBackground()
        ToolsView(viewModel: AppViewModel())
    }
}
