//
//  RhythmDetailView.swift
//  Akorio
//

import SwiftUI

struct RhythmDetailView: View {
    let viewModel: AppViewModel
    let pattern: RhythmPattern

    @State private var bpm: Int
    @State private var playback = RhythmPlaybackEngine()
    @State private var hasSeenTips = false
    @Environment(AppDialogCenter.self) private var dialogs
    @Environment(\.scenePhase) private var scenePhase

    private static let bpmRange = 40...200

    init(viewModel: AppViewModel, pattern: RhythmPattern) {
        self.viewModel = viewModel
        self.pattern = pattern
        _bpm = State(initialValue: pattern.suggestedBPM)
    }

    private var settings: SettingsStore { viewModel.settings }
    private var isFavorite: Bool { settings.favoriteRhythmIDs.contains(pattern.id) }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                header
                HStack(spacing: 6) {
                    RhythmLevelBadge(level: pattern.level)
                    chip(pattern.meter.label)
                    chip(pattern.style.title)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, AppSpacing.screenMargin)
            .padding(.top, AppSpacing.sm)
            .akorioContentWidth()

            currentStroke
                .frame(minHeight: 140, maxHeight: .infinity)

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
        .task {
            // Wait for the push animation so the popup doesn't appear over the previous screen.
            guard (try? await Task.sleep(for: .milliseconds(350))) != nil else { return }
            presentTips()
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

    private var header: some View {
        HStack(alignment: .center) {
            AppNavHeader(title: pattern.title) {
                viewModel.router.goBack()
            }

            Spacer(minLength: AppSpacing.xs)

            Button {
                AkorioHaptics.selection(enabled: settings.hapticEnabled)
                settings.toggleFavoriteRhythm(id: pattern.id)
            } label: {
                Image(systemName: isFavorite ? "bookmark.fill" : "bookmark")
                    .foregroundColor(isFavorite ? AppColor.accent : AppColor.textSecondary)
            }
            .buttonStyle(AppIconButtonStyle())
            .accessibilityLabel(isFavorite ? Text("Favorilerden çıkar") : Text("Favorilere ekle"))
        }
    }

    private func chip(_ text: String) -> some View {
        Text(text)
            .font(.akorio(12, .semibold))
            .foregroundColor(AppColor.textSecondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill(AppColor.track))
    }

    /// The stroke to play right now, large enough to follow from a music stand.
    private var currentStroke: some View {
        let index = playback.activeStepIndex ?? 0
        let step = pattern.steps[index]
        let isPlaying = playback.isPlaying

        return VStack(spacing: AppSpacing.xs) {
            RhythmStrokeGlyph(stroke: step.stroke, restDirection: restDirection(at: index))
                .font(.akorioFixed(88, step.isAccented ? .heavy : .bold))
                .foregroundColor(
                    !isPlaying ? AppColor.textTertiary.opacity(0.5)
                        : step.stroke == .rest ? AppColor.textTertiary.opacity(0.4)
                        : AppColor.accent
                )
                .frame(height: 100)

            Text(pattern.countLabels[index])
                .font(.akorioFixed(32, .bold))
                .foregroundColor(isPlaying ? AppColor.textPrimary : AppColor.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)
    }

    private func restDirection(at index: Int) -> RhythmStroke? {
        guard pattern.subdivision.stepsPerBeat(for: pattern.meter) > 1 else { return nil }
        return index % 2 == 0 ? .down : .up
    }

    private func presentTips() {
        guard !hasSeenTips else { return }
        hasSeenTips = true

        dialogs.present(AppDialog(
            icon: "lightbulb",
            title: String(localized: "Nasıl çalışılır?"),
            bullets: [
                String(localized: "Sayarak çal: ızgaradaki sayıları sesli söyle."),
                String(localized: "Kolun hiç durmasın. Soluk oklarda teli çalmadan aşağı yukarı hareket ettir."),
                String(localized: "Önce telleri susturup sadece ritme odaklan, sonra bir akorla çal."),
                String(localized: "Temiz çalabildiğin bir tempoyla başla, rahatladıkça birkaç BPM artır."),
            ],
            actions: [AppDialogAction(title: String(localized: "Devam Et"))]
        ))
    }
}

/// A stroke arrow; rests draw the silent arm motion when a direction is given, else a dot.
struct RhythmStrokeGlyph: View {
    let stroke: RhythmStroke
    var restDirection: RhythmStroke?

    var body: some View {
        switch stroke {
        case .down: Image(systemName: "arrow.down")
        case .up: Image(systemName: "arrow.up")
        case .mutedDown: Image(systemName: "xmark")
        case .rest:
            if let restDirection {
                Image(systemName: restDirection == .up ? "arrow.up" : "arrow.down")
            } else {
                Image(systemName: "circle.fill").scaleEffect(0.25)
            }
        }
    }
}

/// The full-size pattern: one column per step with its stroke and count.
/// Rests show the arm's silent motion as a faint arrow when the grid alternates down and up.
struct RhythmStepGrid: View {
    let pattern: RhythmPattern
    let activeStepIndex: Int?

    private var stepsPerBeat: Int { pattern.subdivision.stepsPerBeat(for: pattern.meter) }

    var body: some View {
        let labels = pattern.countLabels
        let glyphSize: CGFloat = pattern.steps.count > 8 ? 17 : 24

        HStack(spacing: 2) {
            ForEach(Array(pattern.steps.enumerated()), id: \.offset) { index, step in
                let isActive = index == activeStepIndex
                let isBeat = index % stepsPerBeat == 0

                VStack(spacing: AppSpacing.xs) {
                    RhythmStrokeGlyph(stroke: step.stroke, restDirection: stepsPerBeat > 1 ? (index % 2 == 0 ? .down : .up) : nil)
                        .font(.akorioFixed(glyphSize, step.isAccented ? .heavy : .semibold))
                        .foregroundColor(glyphColor(step, isActive: isActive))
                        .frame(height: 30)

                    Text(labels[index])
                        .font(.akorioFixed(isBeat ? 14 : 12, isBeat ? .bold : .medium))
                        .foregroundColor(isActive ? AppColor.accentText : (isBeat ? AppColor.textPrimary : AppColor.textTertiary))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, AppSpacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: AppRadius.small, style: .continuous)
                        .fill(isActive ? AppColor.accentSoft : .clear)
                )
            }
        }
        .padding(AppSpacing.xs)
        .appCard(padding: AppSpacing.xs)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Ritim kalıbı"))
        .accessibilityValue(Text(pattern.title))
    }

    private func glyphColor(_ step: RhythmStep, isActive: Bool) -> Color {
        if step.stroke == .rest { return AppColor.textTertiary.opacity(0.35) }
        return isActive ? AppColor.accent : AppColor.textPrimary
    }
}

#Preview {
    ZStack {
        AppBackground()
        RhythmDetailView(viewModel: AppViewModel(), pattern: RhythmCatalog.patterns[6])
    }
}
