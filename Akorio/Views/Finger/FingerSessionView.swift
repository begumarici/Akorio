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

            Spacer(minLength: 0)

            VStack(spacing: 1) {
                Button {
                    startBPM = bpm
                    playback.start(exercise, bpm: bpm)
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
        }
        .padding(.horizontal, AppSpacing.screenMargin)
        .padding(.vertical, AppSpacing.sm)
        .akorioContentWidth()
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
        modelContext.insert(PracticeSession(
            durationSeconds: seconds,
            chordTransitionCount: 0,
            bpm: bpm,
            beatsPerChord: 0,
            chordLabels: [],
            fingerExerciseID: exercise.id
        ))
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
