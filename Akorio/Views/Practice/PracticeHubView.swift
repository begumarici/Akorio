//
//  PracticeHubView.swift
//  Akorio
//

import SwiftUI

/// Root of the Practice tab: every kind of exercise.
struct PracticeHubView: View {
    let viewModel: AppViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header

                VStack(spacing: 14) {
                    ExerciseEntryCard(
                        icon: "hand.raised.fingers.spread",
                        title: "Parmak Egzersizleri",
                        subtitle: "Parmaklarını ısıt, el becerini geliştir.",
                        action: viewModel.router.goToFingerExercises
                    )

                    ExerciseEntryCard(
                        icon: "guitars.fill",
                        title: "Akor Geçiş Egzersizleri",
                        subtitle: "Akorlar arasında daha hızlı ve akıcı geçiş yap.",
                        action: viewModel.router.goToChordLevels
                    )

                    ExerciseEntryCard(
                        icon: "music.note",
                        title: "Ritim Egzersizleri",
                        subtitle: "Farklı ritim kalıplarıyla çalımını geliştir.",
                        action: viewModel.router.goToRhythmExercises
                    )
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
                Text("Pratikler")
                    .font(.akorio(28, .bold))
                    .foregroundColor(AppColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("Gitar çalmanı geliştirmek için ihtiyacın olan pratikler.")
                    .font(.akorio(14))
                    .foregroundColor(AppColor.textSecondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Exercise entry card
private struct ExerciseEntryCard: View {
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

#Preview {
    ZStack {
        AppBackground()
        PracticeHubView(viewModel: AppViewModel())
    }
}
