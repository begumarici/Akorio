//
//  RhythmExploreView.swift
//  Akorio
//

import SwiftUI

struct RhythmExploreView: View {
    let viewModel: AppViewModel
    @State private var playback = RhythmPlaybackEngine()
    @Environment(\.scenePhase) private var scenePhase

    private let patterns = RhythmCatalog.patterns

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                AppNavHeader(title: String(localized: "Tüm Ritimleri Keşfet")) {
                    viewModel.router.goBack()
                }

                Text("Farklı tarz ve zorluk seviyelerindeki ritimleri incele, dinle ve pratiğe başla.")
                    .font(.akorio(15))
                    .foregroundColor(AppColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                Text("\(patterns.count) Ritim")
                    .font(.akorio(16, .semibold))
                    .foregroundColor(AppColor.textPrimary)
                    .padding(.top, AppSpacing.xs)

                LazyVStack(spacing: AppSpacing.sm) {
                    ForEach(patterns) { pattern in
                        RhythmPatternRow(
                            pattern: pattern,
                            activeStepIndex: playback.pattern?.id == pattern.id ? playback.activeStepIndex : nil
                        ) {
                            playback.toggle(pattern, bpm: pattern.suggestedBPM)
                        }
                    }
                }
            }
            .padding(AppSpacing.screenMargin)
            .akorioContentWidth()
        }
        .scrollBounceBehavior(.basedOnSize, axes: [.vertical, .horizontal])
        .akorioIntegralWidth()
        .onDisappear { playback.stop() }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { playback.stop() }
        }
    }
}

struct RhythmPatternRow: View {
    let pattern: RhythmPattern
    let activeStepIndex: Int?
    let onPlay: () -> Void

    private var isPlaying: Bool { activeStepIndex != nil }

    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            Button(action: onPlay) {
                Image(systemName: isPlaying ? "stop.fill" : "play.fill")
                    .font(.akorio(18, .bold))
                    .foregroundColor(AppColor.textOnAccent)
                    .frame(width: 48, height: 48)
                    .background(
                        RoundedRectangle(cornerRadius: AppRadius.small, style: .continuous)
                            .fill(AppGradient.accent)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isPlaying ? Text("Durdur") : Text("Dinle"))

            VStack(alignment: .leading, spacing: 6) {
                Text(pattern.title)
                    .font(.akorio(16, .bold))
                    .foregroundColor(AppColor.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                HStack(spacing: 6) {
                    RhythmLevelBadge(level: pattern.level)
                    Text(pattern.meter.label)
                        .font(.akorio(12, .semibold))
                        .foregroundColor(AppColor.textSecondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(AppColor.track))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            RhythmNotationView(pattern: pattern, activeStepIndex: activeStepIndex)
                .frame(width: 124, height: 44)
        }
        .appCard(padding: AppSpacing.sm)
    }
}

struct RhythmLevelBadge: View {
    let level: RhythmLevel

    private var barValue: Double {
        switch level {
        case .beginner: 0.33
        case .intermediate: 0.66
        case .advanced: 1
        }
    }

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "cellularbars", variableValue: barValue)
                .font(.akorio(10, .bold))
            Text(level.title)
                .font(.akorio(12, .semibold))
        }
        .foregroundColor(AppColor.accentText)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Capsule().fill(AppColor.accentSoft))
    }
}

/// Strokes over a beat ruler: long ticks on beats, short ticks on subdivisions.
struct RhythmNotationView: View {
    let pattern: RhythmPattern
    var activeStepIndex: Int?

    var body: some View {
        GeometryReader { proxy in
            let count = pattern.steps.count
            let stepWidth = proxy.size.width / CGFloat(count)
            let stepsPerBeat = pattern.subdivision.stepsPerBeat(for: pattern.meter)
            let glyphSize = min(18, stepWidth * 1.3)

            VStack(spacing: 4) {
                HStack(spacing: 0) {
                    ForEach(Array(pattern.steps.enumerated()), id: \.offset) { index, step in
                        glyph(for: step)
                            .font(.akorioFixed(glyphSize, step.isAccented ? .heavy : .semibold))
                            .foregroundColor(index == activeStepIndex ? AppColor.accent : AppColor.textPrimary)
                            .frame(width: stepWidth)
                    }
                }
                .frame(maxHeight: .infinity)

                HStack(alignment: .top, spacing: 0) {
                    ForEach(0..<count, id: \.self) { index in
                        let isBeat = index % stepsPerBeat == 0
                        Rectangle()
                            .fill(index == activeStepIndex ? AppColor.accent : AppColor.textTertiary)
                            .frame(width: 1.5, height: isBeat ? 8 : 4)
                            .frame(width: stepWidth)
                    }
                }
                .background(alignment: .top) {
                    Rectangle()
                        .fill(AppColor.textTertiary)
                        .frame(width: stepWidth * CGFloat(count - 1) + 1.5, height: 1.5)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(pattern.spokenNotation))
    }

    @ViewBuilder
    private func glyph(for step: RhythmStep) -> some View {
        switch step.stroke {
        case .down: Image(systemName: "arrow.down")
        case .up: Image(systemName: "arrow.up")
        case .mutedDown: Image(systemName: "xmark")
        case .rest: Color.clear.frame(height: 1)
        }
    }
}

private extension RhythmPattern {
    var spokenNotation: String {
        steps.compactMap { step -> String? in
            switch step.stroke {
            case .down: String(localized: "aşağı")
            case .up: String(localized: "yukarı")
            case .mutedDown: String(localized: "susturulmuş")
            case .rest: nil
            }
        }
        .joined(separator: ", ")
    }
}

#Preview {
    ZStack {
        AppBackground()
        RhythmExploreView(viewModel: AppViewModel())
    }
}
