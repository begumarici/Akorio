//
//  RhythmPlayerView.swift
//  Akorio
//

import SwiftUI

struct RhythmPlayerView: View {
    let viewModel: AppViewModel

    @State private var pattern: RhythmPattern
    @State private var bpm: Int
    @State private var playback = RhythmPlaybackEngine()
    @Environment(\.scenePhase) private var scenePhase

    private static let bpmRange = 40...200

    init(viewModel: AppViewModel, patternID: String?) {
        self.viewModel = viewModel
        let pattern = patternID.flatMap { RhythmCatalog.pattern(id: $0) } ?? RhythmCatalog.patterns[0]
        _pattern = State(initialValue: pattern)
        _bpm = State(initialValue: pattern.suggestedBPM)
    }

    private var settings: SettingsStore { viewModel.settings }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                AppNavHeader(title: String(localized: "Ritim Metronomu")) {
                    viewModel.router.goBack()
                }
                patternMenu
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, AppSpacing.screenMargin)
            .padding(.top, AppSpacing.sm)
            .akorioContentWidth()

            RhythmCurrentStroke(pattern: pattern, activeStepIndex: playback.activeStepIndex, isPlaying: playback.isPlaying)
                .frame(minHeight: 120, maxHeight: .infinity)

            RhythmStepGrid(pattern: pattern, activeStepIndex: playback.activeStepIndex)
                .padding(.horizontal, AppSpacing.screenMargin)
                .akorioContentWidth()

            VStack(spacing: 4) {
                AppWheelPicker(
                    value: bpm,
                    range: Self.bpmRange,
                    title: "BPM",
                    hapticEnabled: settings.hapticEnabled,
                    itemWidth: 84,
                    itemHeight: 64,
                    selectedFontSize: 40,
                    fontSize: 20,
                    onChange: { bpm = $0 }
                )
                .frame(height: 64)

                Text(bpm == pattern.suggestedBPM ? LocalizedStringKey("BPM · Önerilen") : LocalizedStringKey("BPM"))
                    .font(.akorio(13, .semibold))
                    .foregroundColor(AppColor.accentText)
            }
            .padding(.top, AppSpacing.lg)
            .akorioContentWidth()

            Button {
                playback.toggle(pattern, bpm: bpm)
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
        .onChange(of: playback.isPlaying) { _, isPlaying in
            UIApplication.shared.isIdleTimerDisabled = isPlaying
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { playback.stop() }
        }
        .onDisappear {
            playback.stop()
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }

    private var patternMenu: some View {
        Menu {
            ForEach(RhythmLevel.allCases, id: \.self) { level in
                Section(level.title) {
                    ForEach(RhythmCatalog.patterns.filter { $0.level == level }) { option in
                        Button {
                            select(option)
                        } label: {
                            if option == pattern {
                                Label(option.title, systemImage: "checkmark")
                            } else {
                                Text(option.title)
                            }
                        }
                    }
                }
            }
        } label: {
            HStack(spacing: AppSpacing.sm) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(pattern.title)
                        .font(.akorio(17, .bold))
                        .foregroundColor(AppColor.textPrimary)
                    HStack(spacing: 6) {
                        RhythmLevelBadge(level: pattern.level)
                        RhythmTagChip(text: pattern.meter.label)
                        RhythmTagChip(text: pattern.style.title)
                    }
                }
                Spacer(minLength: AppSpacing.xs)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.akorio(14, .bold))
                    .foregroundColor(AppColor.accent)
                    .accessibilityHidden(true)
            }
            .appCard(padding: AppSpacing.sm)
        }
        .accessibilityLabel(Text("Ritim seç"))
        .accessibilityValue(Text(pattern.title))
    }

    private func select(_ option: RhythmPattern) {
        playback.stop()
        pattern = option
        bpm = option.suggestedBPM
    }
}

#Preview {
    ZStack {
        AppBackground()
        RhythmPlayerView(viewModel: AppViewModel(), patternID: nil)
    }
}
