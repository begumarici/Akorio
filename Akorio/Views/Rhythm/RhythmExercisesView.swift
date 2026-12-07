//
//  RhythmExercisesView.swift
//  Akorio
//

import SwiftData
import SwiftUI

struct RhythmExercisesView: View {
    let viewModel: AppViewModel

    @Query(PracticeSession.rhythmHistory) private var rhythmSessions: [PracticeSession]

    private var plan: RhythmSessionPlan {
        RhythmSessionPlanner.plan(records: rhythmSessions.compactMap(\.rhythmRecord))
    }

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

                RhythmDailySessionCard(plan: plan) {
                    viewModel.router.goToRhythmSession(plan)
                }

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

private struct RhythmDailySessionCard: View {
    let plan: RhythmSessionPlan
    let onStart: () -> Void

    private var minutes: Int { Int((Double(plan.totalSeconds) / 60).rounded()) }

    private var contents: String {
        let hasWarmUp = plan.steps.contains { $0.kind == .warmUp }
        let hasReview = plan.steps.contains { $0.kind == .review }
        let rounds = String(format: String(localized: "%lld tur"), plan.focusRoundCount)
        let parts = [hasWarmUp ? String(localized: "Isınma") : nil, rounds, hasReview ? String(localized: "Tekrar") : nil]
        return parts.compactMap { $0 }.joined(separator: " · ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack {
                Text("Günün Seansı")
                    .textCase(.uppercase)
                    .font(.akorio(12, .bold))
                    .tracking(0.6)
                    .foregroundColor(AppColor.accentText)
                Spacer()
                Label(String(format: String(localized: "~%lld dk"), minutes), systemImage: "clock")
                    .font(.akorio(13, .semibold))
                    .foregroundColor(AppColor.textSecondary)
            }

            HStack(alignment: .center, spacing: AppSpacing.sm) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(plan.focus.title)
                        .font(.akorio(20, .bold))
                        .foregroundColor(AppColor.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    RhythmLevelBadge(level: plan.focus.level)
                }

                Spacer(minLength: AppSpacing.xs)

                RhythmNotationView(pattern: plan.focus)
                    .frame(width: 110, height: 44)
            }

            Text(String(format: String(localized: "%@ · %lld BPM'den başla"), contents, plan.startBPM))
                .font(.akorio(13))
                .foregroundColor(AppColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Button(action: onStart) {
                HStack(spacing: 8) {
                    Image(systemName: "play.fill")
                    Text("Seansa Başla")
                }
            }
            .buttonStyle(AppPrimaryButtonStyle())
            .padding(.top, AppSpacing.xxs)
        }
        .appCard()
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
    .modelContainer(for: [PracticeSession.self], inMemory: true)
}
