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
    @State private var isPickerPresented = false
    @Environment(AppDialogCenter.self) private var dialogs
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
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    AppNavHeader(title: String(localized: "Ritim Metronomu")) {
                        viewModel.router.goBack()
                    }
                    Spacer(minLength: AppSpacing.xs)
                    Button {
                        dialogs.present(.rhythmPlayerTips)
                    } label: {
                        Image(systemName: "info")
                    }
                    .buttonStyle(AppIconButtonStyle())
                    .accessibilityLabel(Text("Nasıl çalışılır?"))
                }
                Text("Bir ritim seç, kendi temponla çal.")
                    .font(.akorio(14))
                    .foregroundColor(AppColor.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, AppSpacing.screenMargin)
            .padding(.top, AppSpacing.sm)
            .akorioContentWidth()

            tempoReadout
                .padding(.horizontal, AppSpacing.screenMargin)
                .padding(.top, AppSpacing.sm)
                .akorioContentWidth()

            RhythmCurrentStroke(pattern: pattern, activeStepIndex: playback.activeStepIndex, isPlaying: playback.isPlaying)
                .frame(minHeight: 120, maxHeight: .infinity)

            RhythmStepGrid(pattern: pattern, activeStepIndex: playback.activeStepIndex)
                .padding(.horizontal, AppSpacing.screenMargin)
                .akorioContentWidth()

            patternCard
                .padding(.horizontal, AppSpacing.screenMargin)
                .padding(.top, AppSpacing.md)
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
        .sheet(isPresented: $isPickerPresented) {
            RhythmPatternPickerSheet(selectedID: pattern.id, favoriteIDs: settings.favoriteRhythmIDs) { select($0) }
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .appTip(.rhythmPlayer, settings: settings, dialogs: dialogs) { .rhythmPlayerTips }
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

    private var tempoReadout: some View {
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

            Text(bpm == pattern.suggestedBPM ? LocalizedStringKey("BPM · Önerilen") : LocalizedStringKey("BPM"))
                .font(.akorio(14, .semibold))
                .foregroundColor(AppColor.accentText)
        }
    }

    /// Arrows step through the catalog; the middle opens the full list.
    private var patternCard: some View {
        HStack(spacing: AppSpacing.xs) {
            stepButton(by: -1, icon: "chevron.left", label: "Önceki ritim")

            Button {
                isPickerPresented = true
            } label: {
                VStack(spacing: 2) {
                    HStack(spacing: 6) {
                        Text(pattern.title)
                            .font(.akorio(17, .bold))
                            .foregroundColor(AppColor.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.akorio(12, .bold))
                            .foregroundColor(AppColor.accent)
                            .accessibilityHidden(true)
                    }
                    Text(verbatim: "\(pattern.level.title) · \(pattern.meter.label)")
                        .font(.akorio(13))
                        .foregroundColor(AppColor.textSecondary)
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Ritim seç"))
            .accessibilityValue(Text(pattern.title))

            stepButton(by: 1, icon: "chevron.right", label: "Sonraki ritim")
        }
        .appCard(padding: AppSpacing.sm)
    }

    private func stepButton(by offset: Int, icon: String, label: LocalizedStringKey) -> some View {
        Button {
            let patterns = RhythmCatalog.patterns
            guard let index = patterns.firstIndex(of: pattern) else { return }
            AkorioHaptics.selection(enabled: settings.hapticEnabled)
            select(patterns[(index + offset + patterns.count) % patterns.count])
        } label: {
            Image(systemName: icon)
                .font(.akorio(15, .bold))
                .foregroundColor(AppColor.textSecondary)
                .frame(width: 40, height: 40)
                .background(Circle().fill(AppColor.track))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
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
    .environment(AppDialogCenter())
}
