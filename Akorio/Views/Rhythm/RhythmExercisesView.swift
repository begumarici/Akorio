//
//  RhythmExercisesView.swift
//  Akorio
//

import SwiftUI

struct RhythmExercisesView: View {
    let viewModel: AppViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                AppNavHeader(title: String(localized: "Ritim Egzersizleri")) {
                    viewModel.router.goBack()
                }

                Text("Farklı ritim kalıplarıyla çalımını geliştir, ritim duygunu güçlendir.")
                    .font(.akorio(15))
                    .foregroundColor(AppColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                RhythmHubCard(
                    icon: "heart",
                    title: "Favori Ritimlerim",
                    subtitle: "Kaydettiğin ritimlere hızlıca eriş."
                ) {
                    viewModel.router.goToRhythmExplore(favoritesOnly: true)
                }

                RhythmHubCard(
                    icon: "square.stack.3d.up.fill",
                    title: "Tüm Ritimleri Keşfet",
                    subtitle: "Tüm ritim kalıplarını incele, seviyene uygun egzersizleri seç."
                ) {
                    viewModel.router.goToRhythmExplore()
                }
            }
            .padding(AppSpacing.screenMargin)
            .akorioContentWidth()
        }
        .scrollBounceBehavior(.basedOnSize, axes: [.vertical, .horizontal])
        .akorioIntegralWidth()
    }
}

private struct RhythmHubCard: View {
    let icon: String
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.akorio(24, .semibold))
                    .foregroundColor(AppColor.textOnAccent)
                    .frame(width: 60, height: 60)
                    .background(
                        RoundedRectangle(cornerRadius: AppRadius.medium)
                            .fill(AppGradient.accent)
                    )
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.akorio(18, .bold))
                        .foregroundColor(AppColor.textPrimary)
                    Text(subtitle)
                        .font(.akorio(13))
                        .foregroundColor(AppColor.textSecondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "chevron.right")
                    .font(.akorio(14, .bold))
                    .foregroundColor(AppColor.accent)
                    .accessibilityHidden(true)
            }
            .appCard()
        }
        .buttonStyle(AppPressableCardStyle())
    }
}

#Preview {
    ZStack {
        AppBackground()
        RhythmExercisesView(viewModel: AppViewModel())
    }
}
