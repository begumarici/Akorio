//
//  RhythmSessionView.swift
//  Akorio
//

import SwiftData
import SwiftUI

struct RhythmSessionView: View {
    let viewModel: AppViewModel

    @State private var session: RhythmSessionController
    @Query(PracticeSession.rhythmHistory) private var rhythmSessions: [PracticeSession]
    @Environment(AppDialogCenter.self) private var dialogs
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase

    init(viewModel: AppViewModel, plan: RhythmSessionPlan) {
        self.viewModel = viewModel
        _session = State(initialValue: RhythmSessionController(plan: plan))
    }

    var body: some View {
        Group {
            if session.phase == .finished {
                summary
            } else {
                practice
            }
        }
        .onAppear {
            session.attach(modelContext)
        }
        .keepsScreenAwake(true)
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { session.pause() }
        }
        .onDisappear {
            session.abandon()
        }
    }

    // MARK: - Practice

    private var practice: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                HStack {
                    AppNavHeader(title: String(localized: "Ritim Seansı")) { requestExit() }
                    Spacer(minLength: AppSpacing.xs)
                    Text(verbatim: "\(session.stepIndex + 1)/\(session.plan.steps.count)")
                        .font(.akorio(15, .semibold))
                        .foregroundColor(AppColor.textSecondary)
                        .monospacedDigit()
                        .accessibilityLabel(Text(String(format: String(localized: "Adım %lld / %lld"), session.stepIndex + 1, session.plan.steps.count)))
                }

                RhythmSessionTrack(
                    stepCount: session.plan.steps.count,
                    stepIndex: session.stepIndex,
                    progress: session.phase == .rating ? 1 : session.stepProgress
                )

                stepInfo
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, AppSpacing.screenMargin)
            .padding(.top, AppSpacing.sm)
            .akorioContentWidth()

            if session.phase == .rating {
                ratingView
                    .frame(maxHeight: .infinity)
                    .padding(.horizontal, AppSpacing.screenMargin)
                    .akorioContentWidth()
            } else {
                HStack(spacing: AppSpacing.md) {
                    if !session.step.chords.isEmpty {
                        chordPanel(session.step.chords)
                    }
                    RhythmCurrentStroke(
                        pattern: session.step.pattern,
                        activeStepIndex: session.playback.activeStepIndex,
                        isPlaying: session.playback.isPlaying
                    )
                }
                .padding(.horizontal, AppSpacing.screenMargin)
                .frame(minHeight: 130, maxHeight: .infinity)
                .akorioContentWidth()

                RhythmStepGrid(pattern: session.step.pattern, activeStepIndex: session.playback.activeStepIndex)
                    .padding(.horizontal, AppSpacing.screenMargin)
                    .akorioContentWidth()

                remainingTime
                    .padding(.top, AppSpacing.lg)

                controls
                    .padding(.horizontal, AppSpacing.screenMargin)
                    .padding(.vertical, AppSpacing.sm)
                    .akorioContentWidth()
            }
        }
    }

    private var stepInfo: some View {
        let step = session.step

        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: AppSpacing.xs) {
                Text(eyebrow(for: step))
                    .textCase(.uppercase)
                    .font(.akorio(12, .bold))
                    .tracking(0.6)
                    .foregroundColor(AppColor.accentText)

                Spacer(minLength: 0)

                if step.isFocus {
                    targetLabel
                }
            }

            HStack(alignment: .firstTextBaseline, spacing: AppSpacing.xs) {
                Text(step.pattern.title)
                    .font(.akorio(20, .bold))
                    .foregroundColor(AppColor.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Spacer(minLength: 0)

                Text(String(format: String(localized: "%lld BPM"), session.currentBPM))
                    .font(.akorio(13, .semibold))
                    .foregroundColor(AppColor.accentText)
                    .monospacedDigit()
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(AppColor.accentSoft))
            }

            Text(step.kind.instruction)
                .font(.akorio(14))
                .foregroundColor(AppColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var targetLabel: some View {
        let target = session.plan.focus.suggestedBPM
        let isAtTarget = session.currentBPM >= target

        return Group {
            if isAtTarget {
                Label("Hedef tempodasın", systemImage: "flag.checkered")
            } else {
                Text(String(format: String(localized: "Hedef %lld BPM"), target))
            }
        }
        .font(.akorio(12, .semibold))
        .foregroundColor(isAtTarget ? AppColor.textOnAccent : AppColor.textSecondary)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(
            Capsule().fill(isAtTarget ? AnyShapeStyle(AppGradient.accent) : AnyShapeStyle(AppColor.track))
        )
        .akorioAnimation(.easeInOut(duration: 0.25), value: isAtTarget)
    }

    private func eyebrow(for step: RhythmSessionStep) -> String {
        guard let round = session.focusRoundNumber else { return step.kind.title }
        return String(
            format: String(localized: "Tur %lld/%lld · %@"),
            round, session.plan.focusRoundCount, step.kind.title
        )
    }

    private func chordPanel(_ chords: [String]) -> some View {
        let bar = session.playback.isPlaying ? session.playback.barIndex : 0
        let current = chords[bar % chords.count]
        let next = chords[(bar + 1) % chords.count]

        return VStack(spacing: AppSpacing.xs) {
            Text(current)
                .font(.akorioFixed(32, .bold))
                .foregroundColor(AppColor.textPrimary)
                .contentTransition(.opacity)

            ChordDiagramView(shape: ChordShapeLibrary.shape(for: current), scale: 1.1)

            if chords.count > 1 {
                Text(String(format: String(localized: "Sıradaki: %@"), next))
                    .font(.akorio(13, .semibold))
                    .foregroundColor(AppColor.accentText)
            }
        }
        .padding(AppSpacing.sm)
        .appCard(padding: AppSpacing.xs)
        .akorioAnimation(.easeOut(duration: 0.15), value: current)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(String(format: String(localized: "Akor: %@"), current)))
    }

    private var remainingTime: some View {
        let seconds = session.remainingSeconds
        return Text(verbatim: String(format: "%d:%02d", seconds / 60, seconds % 60))
            .font(.akorioFixed(28, .bold))
            .foregroundColor(session.phase == .playing ? AppColor.textPrimary : AppColor.textTertiary)
            .monospacedDigit()
            .accessibilityLabel(Text("Kalan süre"))
            .accessibilityValue(Text(Duration.seconds(seconds).formatted(.units(allowed: [.minutes, .seconds], width: .wide))))
    }

    private var controls: some View {
        HStack(spacing: AppSpacing.sm) {
            Button {
                session.togglePlayback()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: session.phase == .playing ? "pause.fill" : "play.fill")
                    Text(playLabel)
                }
            }
            .buttonStyle(AppPrimaryButtonStyle())

            Button {
                requestSkip()
            } label: {
                Image(systemName: "forward.end.fill")
            }
            .buttonStyle(AppIconButtonStyle())
            .accessibilityLabel(Text("Adımı atla"))
        }
    }

    private var playLabel: LocalizedStringKey {
        switch session.phase {
        case .playing: "Duraklat"
        case .paused: "Devam Et"
        default: "Başlat"
        }
    }

    // MARK: - Rating

    private var ratingView: some View {
        let isLastRound = session.focusRoundNumber == session.plan.focusRoundCount

        return VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("Bu tur nasıldı?")
                .font(.akorio(22, .bold))
                .foregroundColor(AppColor.textPrimary)
                .accessibilityAddTraits(.isHeader)

            Text(isLastRound
                 ? LocalizedStringKey("Bir sonraki seansın temposu zorlanmana bağlı olarak ayarlanır.")
                 : LocalizedStringKey("Sonraki turun temposu zorlanmana bağlı olarak ayarlanır."))
                .font(.akorio(14))
                .foregroundColor(AppColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, AppSpacing.xs)

            ForEach(RhythmRating.allCases, id: \.self) { rating in
                RhythmRatingButton(
                    rating: rating,
                    resultBPM: RhythmSessionPlanner.nextBPM(session.focusBPM, after: rating)
                ) {
                    AkorioHaptics.selection(enabled: viewModel.settings.hapticEnabled)
                    session.rate(rating)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Summary

    private var summary: some View {
        let plan = session.plan
        let completedStop = session.targetReached && plan.isCurrentStop
        let seconds = session.completedSeconds

        return VStack(spacing: AppSpacing.lg) {
            Spacer(minLength: 0)

            Image(systemName: completedStop ? "trophy.fill" : "checkmark")
                .font(.system(size: 38, weight: .bold))
                .foregroundColor(AppColor.accent)
                .frame(width: 104, height: 104)
                .background(Circle().fill(AppColor.accentSoft))
                .accessibilityHidden(true)

            VStack(spacing: 6) {
                Text("Seans tamamlandı")
                    .font(.akorio(AppTypography.Size.largeTitle, .bold))
                    .foregroundColor(AppColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(plan.focus.title)
                    .font(.akorio(15, .medium))
                    .foregroundColor(AppColor.textSecondary)
            }
            .multilineTextAlignment(.center)

            AppStatStrip(stats: [
                AppStat(
                    icon: "clock",
                    value: String(format: "%d:%02d", seconds / 60, seconds % 60),
                    title: String(localized: "Süre")
                ),
                AppStat(
                    icon: "metronome",
                    value: "\(plan.startBPM) → \(session.focusBPM)",
                    title: String(localized: "BPM")
                ),
                AppStat(
                    icon: "repeat",
                    value: "\(plan.focusRoundCount)",
                    title: String(localized: "Tur")
                ),
            ])

            Text(summaryMessage(completedStop: completedStop))
                .font(.akorio(14, .medium))
                .foregroundColor(completedStop || session.targetReached ? AppColor.accentText : AppColor.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)

            if viewModel.router.sessionReturnsHome {
                Button("Ana Sayfaya Dön") { viewModel.router.closeRhythmSession() }
                    .buttonStyle(AppPrimaryButtonStyle())
            } else {
                summaryActions
            }
        }
        .padding(.horizontal, AppSpacing.screenMargin)
        .padding(.vertical, AppSpacing.sm)
        .akorioContentWidth()
    }

    /// Leads on to wherever the path now stands, which is the next pattern once this one is complete.
    private var summaryActions: some View {
        let currentStop = RhythmSessionPlanner.plan(records: rhythmSessions.compactMap(\.rhythmRecord)).focus

        return VStack(spacing: 1) {
            Button {
                viewModel.router.returnToRhythmExercises(openingPatternID: currentStop.id)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "play.fill")
                    Text(String(format: String(localized: "Devam et: %@"), currentStop.title))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            .buttonStyle(AppPrimaryButtonStyle())

            Button {
                viewModel.router.returnToRhythmExercises()
            } label: {
                Text("Ritim Egzersizlerine dön")
                    .font(.akorio(14, .semibold))
                    .foregroundColor(AppColor.accentText)
                    .frame(maxWidth: .infinity, minHeight: 40)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private func summaryMessage(completedStop: Bool) -> String {
        let plan = session.plan
        if completedStop {
            guard let next = plan.nextStop else {
                return String(format: String(localized: "%@ tamamlandı. Yolun sonuna ulaştın."), plan.focus.title)
            }
            return String(format: String(localized: "%@ tamamlandı. Sırada %@ var."), plan.focus.title, next.title)
        }
        if session.targetReached {
            return String(localized: "Bu ritmi hedef tempoda çalabiliyorsun.")
        }
        if session.focusBPM >= plan.focus.suggestedBPM {
            return String(localized: "Hedef tempoya ulaştın. Sonraki seansta bu tempoda zorlanmadan çalarsan ritim biter.")
        }
        return String(format: String(localized: "Sonraki seansta %lld BPM'den devam edeceksin."), session.focusBPM)
    }

    // MARK: - Leaving

    private func requestSkip() {
        guard session.isTargetRound else {
            session.skip()
            return
        }

        session.pause()
        dialogs.present(AppDialog(
            icon: "forward.end.fill",
            title: String(localized: "Hedef tur atlansın mı?"),
            message: String(localized: "Hedef tempodaki turu atlarsan ritim tamamlanmamış sayılır."),
            actions: [
                AppDialogAction(title: String(localized: "Yine de atla"), role: .destructive) { _ in
                    session.skip()
                },
                AppDialogAction(title: String(localized: "Devam Et"), role: .cancel),
            ]
        ))
    }

    private func requestExit() {
        guard session.practicedSeconds > 0 else {
            viewModel.router.closeRhythmSession()
            return
        }

        session.pause()
        dialogs.present(AppDialog(
            icon: "flag.checkered",
            title: String(localized: "Seanstan çıkılsın mı?"),
            message: String(localized: "Yarım kalan seans kaydedilmez ve seriye sayılmaz."),
            actions: [
                AppDialogAction(title: String(localized: "Çık"), role: .destructive) { _ in
                    viewModel.router.closeRhythmSession()
                },
                AppDialogAction(title: String(localized: "Devam Et"), role: .cancel),
            ]
        ))
    }
}

private struct RhythmSessionTrack: View {
    let stepCount: Int
    let stepIndex: Int
    let progress: Double

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<stepCount, id: \.self) { index in
                Capsule()
                    .fill(AppColor.track)
                    .overlay(alignment: .leading) {
                        GeometryReader { proxy in
                            Capsule()
                                .fill(AppColor.accent)
                                .frame(width: proxy.size.width * fill(for: index))
                        }
                    }
                    .frame(height: 6)
            }
        }
        .accessibilityHidden(true)
    }

    private func fill(for index: Int) -> Double {
        if index < stepIndex { return 1 }
        if index == stepIndex { return progress }
        return 0
    }
}

private struct RhythmRatingButton: View {
    let rating: RhythmRating
    let resultBPM: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: AppSpacing.sm) {
                Image(systemName: rating.icon)
                    .font(.akorio(18, .semibold))
                    .foregroundColor(AppColor.accent)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(AppColor.accentSoft))
                    .accessibilityHidden(true)

                Text(rating.title)
                    .font(.akorio(17, .bold))
                    .foregroundColor(AppColor.textPrimary)

                Spacer(minLength: AppSpacing.xs)

                Text(String(format: String(localized: "%lld BPM"), resultBPM))
                    .font(.akorio(14, .semibold))
                    .foregroundColor(AppColor.textSecondary)
                    .monospacedDigit()
            }
            .appCard(padding: AppSpacing.md)
        }
        .buttonStyle(AppPressableCardStyle())
    }
}

#Preview {
    ZStack {
        AppBackground()
        RhythmSessionView(viewModel: AppViewModel(), plan: RhythmSessionPlanner.plan(records: []))
    }
    .environment(AppDialogCenter())
}
