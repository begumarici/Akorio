//
//  FingerSessionView.swift
//  Akorio
//

import SwiftData
import SwiftUI

struct FingerSessionView: View {
    let viewModel: AppViewModel
    let exercise: FingerExercise

    @State private var bpm: Int
    /// The tempo the session began at, for the summary.
    @State private var startBPM: Int
    @State private var playback = FingerPlaybackEngine()
    @State private var recordedSession: PracticeSession?
    @Query(PracticeSession.fingerHistory) private var history: [PracticeSession]
    @State private var rating: RhythmRating?
    @Environment(AppDialogCenter.self) private var dialogs
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase

    init(viewModel: AppViewModel, plan: FingerSessionPlan) {
        self.viewModel = viewModel
        self.exercise = plan.exercise
        _bpm = State(initialValue: plan.startBPM)
        _startBPM = State(initialValue: plan.startBPM)
    }

    private var settings: SettingsStore { viewModel.settings }

    /// The exercise's session before the one just played.
    private var previousSession: PracticeSession? {
        history.first { $0.fingerExerciseID == exercise.id && $0.id != recordedSession?.id }
    }

    private func nextBPM(after rating: RhythmRating?) -> Int {
        exercise.nextBPM(bpm, after: rating, previous: previousSession)
    }

    var body: some View {
        Group {
            if playback.isFinished {
                summary
            } else {
                practice
            }
        }
        .onChange(of: bpm) { _, newValue in
            playback.changeTempo(to: newValue)
        }
        .onChange(of: playback.isFinished) { _, finished in
            if finished { record() }
        }
        .keepsScreenAwake(true)
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { playback.pause() }
        }
        .onDisappear {
            playback.stop()
        }
    }

    private var practice: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                AppNavHeader(title: exercise.title) {
                    requestExit()
                }
                Text(verbatim: exercise.hint)
                    .font(.akorio(14))
                    .foregroundColor(AppColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, AppSpacing.screenMargin)
            .padding(.top, AppSpacing.sm)
            .akorioContentWidth()

            Spacer(minLength: AppSpacing.md)

            FingerFretboardView(exercise: exercise, activeNoteIndex: playback.activeNoteIndex)
                .appCard(padding: AppSpacing.md)
                .padding(.horizontal, AppSpacing.screenMargin)
                .akorioContentWidth()

            sessionInfo
                .padding(.top, AppSpacing.sm)

            Spacer(minLength: AppSpacing.md)

            tempoPicker
                .padding(.horizontal, AppSpacing.screenMargin)
                .akorioContentWidth()

            Button {
                togglePlayback()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: playback.isPlaying ? "pause.fill" : "play.fill")
                    Text(playLabel)
                }
            }
            .buttonStyle(AppPrimaryButtonStyle())
            .padding(.horizontal, AppSpacing.screenMargin)
            .padding(.vertical, AppSpacing.sm)
            .akorioContentWidth()
        }
    }

    private var summary: some View {
        let seconds = Int(playback.playedTime.rounded())
        let bpmText = startBPM == bpm ? "\(bpm)" : "\(startBPM) → \(bpm)"

        return VStack(spacing: AppSpacing.lg) {
            Spacer(minLength: 0)

            Image(systemName: "checkmark")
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
                Text(verbatim: exercise.title)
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
                AppStat(icon: "metronome", value: bpmText, title: String(localized: "BPM")),
            ])

            ratingSection

            Spacer(minLength: 0)

            VStack(spacing: 1) {
                Button {
                    restart()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.counterclockwise")
                        Text("Tekrar Pratik Yap")
                    }
                }
                .buttonStyle(AppPrimaryButtonStyle())

                Button {
                    viewModel.router.closeFingerSession()
                } label: {
                    Text(viewModel.router.sessionReturnsHome ? "Ana Sayfaya Dön" : "Parmak Egzersizlerine dön")
                        .font(.akorio(14, .semibold))
                        .foregroundColor(AppColor.accentText)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            // The rating sets the next tempo, so the session can't be left without one.
            .disabled(rating == nil)
            .opacity(rating == nil ? 0.4 : 1)
            .animation(.easeInOut(duration: 0.2), value: rating)
        }
        .padding(.horizontal, AppSpacing.screenMargin)
        .padding(.vertical, AppSpacing.sm)
        .akorioContentWidth()
    }

    /// How the session felt sets the tempo the next one starts at. Pressing the chosen one again takes it back.
    private var ratingSection: some View {
        VStack(spacing: AppSpacing.sm) {
            Text("Bu seans nasıldı?")
                .font(.akorio(17, .bold))
                .foregroundColor(AppColor.textPrimary)
                .accessibilityAddTraits(.isHeader)

            HStack(spacing: AppSpacing.xs) {
                ForEach(RhythmRating.allCases, id: \.self) { option in
                    FingerRatingButton(
                        rating: option,
                        resultBPM: nextBPM(after: option),
                        isSelected: rating == option
                    ) {
                        rate(option)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func rate(_ newRating: RhythmRating) {
        AkorioHaptics.selection(enabled: settings.hapticEnabled)
        rating = rating == newRating ? nil : newRating
        recordedSession?.fingerRating = rating
        try? modelContext.save()
    }

    /// Plays again at the tempo the rating called for.
    private func restart() {
        bpm = nextBPM(after: rating)
        startBPM = bpm
        rating = nil
        recordedSession = nil
        playback.start(exercise, bpm: bpm)
    }

    /// The whole session before starting, then a wall-clock countdown.
    private var sessionInfo: some View {
        TimelineView(.animation(minimumInterval: 0.2, paused: !playback.isPlaying)) { context in
            let seconds = Int((playback.remaining(at: context.date) ?? exercise.duration(atBPM: bpm)).rounded(.up))

            Label {
                Text(verbatim: String(format: "%d:%02d", seconds / 60, seconds % 60))
            } icon: {
                Image(systemName: "clock")
            }
            .font(.akorio(14, .semibold))
            .foregroundColor(AppColor.textSecondary)
            .monospacedDigit()
        }
    }

    private var playLabel: LocalizedStringKey {
        if playback.isPlaying { return "Duraklat" }
        return playback.hasStarted && !playback.isFinished ? "Devam Et" : "Başlat"
    }

    private func togglePlayback() {
        if playback.isPlaying {
            playback.pause()
        } else if playback.hasStarted && !playback.isFinished {
            playback.resume()
        } else {
            startBPM = bpm
            playback.start(exercise, bpm: bpm)
        }
    }

    private func record() {
        let seconds = Int(playback.playedTime.rounded())
        guard seconds > 0 else { return }
        let session = PracticeSession(
            durationSeconds: seconds,
            chordTransitionCount: 0,
            bpm: bpm,
            beatsPerChord: 0,
            chordLabels: [],
            fingerExerciseID: exercise.id
        )
        modelContext.insert(session)
        recordedSession = session
        try? modelContext.save()
    }

    private func requestExit() {
        guard playback.hasStarted && !playback.isFinished else {
            viewModel.router.closeFingerSession()
            return
        }

        playback.pause()
        dialogs.present(AppDialog(
            icon: "flag.checkered",
            title: String(localized: "Seanstan çıkılsın mı?"),
            message: String(localized: "Yarım kalan seans kaydedilmez ve seriye sayılmaz."),
            actions: [
                AppDialogAction(title: String(localized: "Çık"), role: .destructive) { _ in
                    viewModel.router.closeFingerSession()
                },
                AppDialogAction(title: String(localized: "Devam Et"), role: .cancel),
            ]
        ))
    }

    private var tempoPicker: some View {
        VStack(spacing: 6) {
            AppWheelPicker(
                value: bpm,
                range: FingerExercise.bpmRange,
                title: "BPM",
                hapticEnabled: settings.hapticEnabled,
                itemWidth: 104,
                itemHeight: 84,
                selectedFontSize: 52,
                fontSize: 24,
                onChange: { bpm = $0 }
            )

            Text(bpm == exercise.suggestedBPM ? LocalizedStringKey("BPM · Önerilen") : LocalizedStringKey("BPM"))
                .font(.akorio(14, .semibold))
                .foregroundColor(AppColor.accentText)
        }
    }
}

private struct FingerRatingButton: View {
    let rating: RhythmRating
    let resultBPM: Int
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            card
        }
        .buttonStyle(AppPressableCardStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder
    private var card: some View {
        let content = VStack(spacing: AppSpacing.xxs) {
            Image(systemName: rating.icon)
                .font(.akorio(18, .semibold))
                .foregroundColor(isSelected ? AppColor.textOnAccent : AppColor.accent)
                .frame(width: 40, height: 40)
                .background(Circle().fill(isSelected ? Color.white.opacity(0.25) : AppColor.accentSoft))
                .accessibilityHidden(true)

            Text(rating.title)
                .font(.akorio(14, .bold))
                .foregroundColor(isSelected ? AppColor.textOnAccent : AppColor.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Text(String(format: String(localized: "%lld BPM"), resultBPM))
                .font(.akorio(12, .semibold))
                .foregroundColor(isSelected ? AppColor.textOnAccent.opacity(0.85) : AppColor.textSecondary)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity)

        if isSelected {
            content
                .padding(AppSpacing.sm)
                .background(RoundedRectangle(cornerRadius: AppRadius.medium).fill(AppGradient.accent))
        } else {
            content.appCard(padding: AppSpacing.sm)
        }
    }
}

#Preview {
    ZStack {
        AppBackground()
        FingerSessionView(
            viewModel: AppViewModel(),
            plan: FingerSessionPlan(exercise: FingerExerciseCatalog.exercises[5], startBPM: 60)
        )
    }
    .environment(AppDialogCenter())
    .modelContainer(for: [PracticeSession.self], inMemory: true)
}
