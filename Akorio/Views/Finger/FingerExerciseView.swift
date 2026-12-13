//
//  FingerExerciseView.swift
//  Akorio
//

import SwiftUI

struct FingerExerciseView: View {
    let viewModel: AppViewModel
    let exercise: FingerExercise

    @State private var bpm: Int
    @State private var playback = FingerPlaybackEngine()
    @Environment(\.scenePhase) private var scenePhase

    private static let bpmRange = 30...200

    init(viewModel: AppViewModel, exercise: FingerExercise) {
        self.viewModel = viewModel
        self.exercise = exercise
        _bpm = State(initialValue: exercise.suggestedBPM)
    }

    private var settings: SettingsStore { viewModel.settings }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                AppNavHeader(title: exercise.title) {
                    viewModel.router.goBack()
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
                playback.toggle(exercise, bpm: bpm)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: playback.isPlaying ? "stop.fill" : "play.fill")
                    Text(playback.isPlaying ? LocalizedStringKey("Durdur") : LocalizedStringKey("Başlat"))
                }
            }
            .buttonStyle(AppPrimaryButtonStyle())
            .padding(.horizontal, AppSpacing.screenMargin)
            .padding(.vertical, AppSpacing.sm)
            .akorioContentWidth()
        }
        .onChange(of: bpm) { _, newValue in
            playback.changeTempo(to: newValue)
        }
        .keepsScreenAwake(playback.isPlaying)
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { playback.stop() }
        }
        .onDisappear {
            playback.stop()
        }
    }

    /// The whole session before starting, then a wall-clock countdown.
    private var sessionInfo: some View {
        TimelineView(.animation(minimumInterval: 0.2, paused: playback.endDate == nil)) { context in
            let seconds = playback.endDate.map { max(0, Int($0.timeIntervalSince(context.date).rounded(.up))) }
                ?? Int(exercise.duration(atBPM: bpm).rounded())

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

    private var tempoPicker: some View {
        VStack(spacing: 6) {
            AppWheelPicker(
                value: bpm,
                range: Self.bpmRange,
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
        FingerExerciseView(viewModel: AppViewModel(), exercise: FingerExerciseCatalog.exercises[5])
    }
}
