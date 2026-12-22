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
                    HubEntryCard(
                        icon: "hand.raised.fingers.spread",
                        title: "Parmak Egzersizleri",
                        subtitle: "Parmaklarını ısıt, el becerini geliştir.",
                        action: viewModel.router.goToFingerExercises
                    )

                    HubEntryCard(
                        icon: "guitars.fill",
                        title: "Akor Geçiş Egzersizleri",
                        subtitle: "Akorlar arasında daha hızlı ve akıcı geçiş yap.",
                        action: viewModel.router.goToChordLevels
                    )

                    HubEntryCard(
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

#Preview {
    ZStack {
        AppBackground()
        PracticeHubView(viewModel: AppViewModel())
    }
}
