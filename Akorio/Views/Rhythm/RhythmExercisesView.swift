//
//  RhythmExercisesView.swift
//  Akorio
//

import SwiftData
import SwiftUI

struct RhythmExercisesView: View {
    let viewModel: AppViewModel

    @Query(PracticeSession.rhythmHistory) private var rhythmSessions: [PracticeSession]

    private var records: [RhythmPracticeRecord] { rhythmSessions.compactMap(\.rhythmRecord) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                AppNavHeader(title: String(localized: "Ritim Egzersizleri")) {
                    viewModel.router.goBack()
                }

                Text("Farklı ritim kalıplarıyla çalış ve ritim duygunu güçlendir.")
                    .font(.akorio(15))
                    .foregroundColor(AppColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                let history = records
                let plan = RhythmSessionPlanner.plan(records: history)
                RhythmContinueCard(plan: plan) {
                    viewModel.router.goToRhythmDetail(id: plan.focus.id)
                }

                RhythmPathStrip(stops: RhythmSessionPlanner.path(records: history)) { pattern in
                    viewModel.router.goToRhythmDetail(id: pattern.id)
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

private struct RhythmContinueCard: View {
    let plan: RhythmSessionPlan
    let onContinue: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("Kaldığın yerden devam et")
                .textCase(.uppercase)
                .font(.akorio(12, .bold))
                .tracking(0.6)
                .foregroundColor(AppColor.accentText)

            HStack(spacing: 14) {
                ZStack {
                    Circle().stroke(AppColor.track, lineWidth: 6)
                    Circle()
                        .trim(from: 0, to: plan.targetProgress)
                        .stroke(AppColor.accent, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text(verbatim: "\(plan.startBPM)")
                        .font(.akorio(15, .bold))
                        .foregroundColor(AppColor.textPrimary)
                        .monospacedDigit()
                }
                .frame(width: 58, height: 58)
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 4) {
                    Text(plan.focus.title)
                        .font(.akorio(19, .bold))
                        .foregroundColor(AppColor.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Text(String(
                        format: String(localized: "%lld BPM · Hedef %lld · ~%lld dk"),
                        plan.startBPM, plan.focus.suggestedBPM, plan.totalMinutes
                    ))
                    .font(.akorio(13))
                    .foregroundColor(AppColor.textSecondary)

                    if plan.startsAtTarget && plan.isCurrentStop {
                        Text("Hedef tempoda çal ve ritmi tamamla.")
                            .font(.akorio(13, .semibold))
                            .foregroundColor(AppColor.accentText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                Spacer(minLength: 0)
            }

            Button(action: onContinue) {
                HStack(spacing: 8) {
                    Image(systemName: "play.fill")
                    Text("Devam et")
                }
            }
            .buttonStyle(AppPrimaryButtonStyle())
            .padding(.top, AppSpacing.xxs)
        }
        .appCard()
    }
}

private struct RhythmPathStrip: View {
    let stops: [RhythmPathStop]
    let onSelect: (RhythmPattern) -> Void

    private static let nodeSize: CGFloat = 48
    private static let spacing: CGFloat = 18

    private var passedCount: Int { stops.filter { $0.state == .passed }.count }

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack(alignment: .firstTextBaseline) {
                RhythmSectionTitle(text: "Yolun")
                Spacer()
                Text(verbatim: "\(passedCount) / \(stops.count)")
                    .font(.akorio(13, .semibold))
                    .foregroundColor(AppColor.textSecondary)
                    .monospacedDigit()
            }

            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: Self.spacing) {
                        ForEach(Array(stops.enumerated()), id: \.element.id) { index, stop in
                            Button { onSelect(stop.pattern) } label: {
                                RhythmPathNode(stop: stop, size: Self.nodeSize)
                            }
                            .buttonStyle(.plain)
                            .disabled(stop.state == .upcoming)
                            .background(alignment: .top) {
                                if index < stops.count - 1 {
                                    Capsule()
                                        .fill(stop.state == .passed ? AppColor.accent : AppColor.track)
                                        .frame(width: Self.nodeSize + Self.spacing, height: 4)
                                        .offset(x: (Self.nodeSize + Self.spacing) / 2, y: Self.nodeSize / 2 - 2)
                                }
                            }
                            .id(stop.id)
                        }
                    }
                    .padding(.horizontal, AppSpacing.screenMargin)
                    .padding(.vertical, 6)
                }
                .padding(.horizontal, -AppSpacing.screenMargin)
                .onAppear {
                    if let current = stops.first(where: { $0.state == .current }) {
                        proxy.scrollTo(current.id, anchor: .center)
                    }
                }
            }
        }
    }
}

private struct RhythmPathNode: View {
    let stop: RhythmPathStop
    let size: CGFloat

    private var icon: String {
        switch stop.state {
        case .passed: "checkmark"
        case .current: "play.fill"
        case .upcoming: "lock.fill"
        }
    }

    private var shortTitle: String {
        "\(stop.pattern.style.title) \(stop.pattern.number)"
    }

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.akorio(17, .bold))
                .foregroundColor(iconColor)
                .frame(width: size, height: size)
                .background(Circle().fill(fill))
                .background(
                    Circle()
                        .fill(AppColor.accentSoft)
                        .padding(stop.state == .current ? -5 : 0)
                )
            Text(verbatim: shortTitle)
                .font(.akorio(11, stop.state == .current ? .bold : .medium))
                .foregroundColor(stop.state == .current ? AppColor.accentText : AppColor.textSecondary)
                .lineLimit(1)
                .fixedSize()
        }
        .frame(width: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(stop.pattern.title)
        .accessibilityValue(accessibilityState)
    }

    private var fill: AnyShapeStyle {
        switch stop.state {
        case .passed: AnyShapeStyle(AppGradient.accent)
        case .current: AnyShapeStyle(AppColor.surface)
        case .upcoming: AnyShapeStyle(AppColor.track)
        }
    }

    private var iconColor: Color {
        switch stop.state {
        case .passed: AppColor.textOnAccent
        case .current: AppColor.accent
        case .upcoming: AppColor.textTertiary
        }
    }

    private var accessibilityState: String {
        switch stop.state {
        case .passed: String(localized: "Tamamlandı")
        case .current: String(localized: "Şu an burada")
        case .upcoming: String(localized: "Kilitli")
        }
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
