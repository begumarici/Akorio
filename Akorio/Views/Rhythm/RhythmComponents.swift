//
//  RhythmComponents.swift
//  Akorio
//

import SwiftUI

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

struct RhythmSectionTitle: View {
    private let text: Text

    init(text: LocalizedStringKey) { self.text = Text(text) }
    init(verbatim: String) { text = Text(verbatim: verbatim) }

    var body: some View {
        text
            .textCase(.uppercase)
            .font(.akorio(12, .bold))
            .tracking(0.6)
            .foregroundColor(AppColor.textSecondary)
            .accessibilityAddTraits(.isHeader)
    }
}

struct RhythmTagChip: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.akorio(12, .semibold))
            .foregroundColor(AppColor.textSecondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill(AppColor.track))
    }
}

/// The stroke to play right now, large enough to follow from a music stand.
struct RhythmCurrentStroke: View {
    let pattern: RhythmPattern
    let activeStepIndex: Int?
    let isPlaying: Bool

    var body: some View {
        let index = activeStepIndex ?? 0
        let step = pattern.steps[index]

        VStack(spacing: AppSpacing.xs) {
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
