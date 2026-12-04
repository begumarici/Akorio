//
//  TunerPitchView.swift
//  Akorio
//

import SwiftUI

struct TunerPitchView: View {
    let pitch: NotePitch?
    let isInTune: Bool
    let statusColor: Color
    var scale: CGFloat = 1

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var history: [TraceSample] = []
    @State private var segment = 0

    private var size: CGSize { CGSize(width: 350 * scale, height: 300 * scale) }
    private var centerX: CGFloat { size.width / 2 }
    private var markerY: CGFloat { 92 * scale }
    private var lineBottom: CGFloat { 254 * scale }
    private var centerLineEnd: CGFloat { lineBottom - 44 * scale }
    private var halfRange: CGFloat { size.width / 2 - 44 * scale }
    private var scrollSpeed: CGFloat { 36 * scale }
    private var lifetime: TimeInterval { Double((lineBottom - markerY) / scrollSpeed) }

    private var cents: Double { pitch?.cents ?? 0 }
    private var isFlat: Bool { (pitch?.cents ?? 0) < -5 }
    private var isSharp: Bool { (pitch?.cents ?? 0) > 5 }

    private func x(forCents value: Double) -> CGFloat {
        centerX + CGFloat(max(-50, min(50, value)) / 50) * halfRange
    }

    var body: some View {
        ZStack {
            TimelineView(.animation) { timeline in
                let now = timeline.date.timeIntervalSinceReferenceDate
                ZStack {
                    grid(now: now)
                    trace(now: now)
                }
            }

            Rectangle()
                .fill(LinearGradient(
                    colors: [AppColor.accent.opacity(0), AppColor.accent],
                    startPoint: .top, endPoint: .init(x: 0.5, y: 0.35)))
                .frame(width: 2 * scale, height: centerLineEnd)
                .position(x: centerX, y: centerLineEnd / 2)

            accidental("♭", isActive: isFlat)
                .position(x: 34 * scale, y: 30 * scale)
            accidental("♯", isActive: isSharp)
                .position(x: size.width - 34 * scale, y: 30 * scale)

            marker
                .position(x: x(forCents: cents), y: markerY)

            noteReadout
                .position(x: centerX, y: lineBottom + 2 * scale)
        }
        .frame(width: size.width, height: size.height)
        .akorioAnimation(.spring(response: 0.25, dampingFraction: 0.8), value: cents)
        .akorioAnimation(.spring(response: 0.25, dampingFraction: 1.0), value: isInTune)
        .onChange(of: pitch?.cents) { _, new in
            let now = Date.timeIntervalSinceReferenceDate
            history.removeAll { now - $0.time > lifetime }
            guard let new else {
                segment += 1
                return
            }
            history.append(TraceSample(time: now, cents: new, segment: segment))
        }
        .onChange(of: noteKey) { _, _ in segment += 1 }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Akort Aleti"))
        .accessibilityValue(Text(accessibilityValue))
    }

    private var noteKey: String? {
        pitch.map { "\($0.noteName)\($0.octave)" }
    }

    private var accessibilityValue: String {
        guard let pitch else { return "—" }
        return "\(pitch.noteName)\(pitch.octave), \(Int(pitch.cents.rounded())) cents"
    }

    // MARK: - Grid
    private func grid(now: TimeInterval) -> some View {
        Canvas { context, canvasSize in
            let step = 22 * scale
            let top = 40 * scale
            let offset = reduceMotion ? 0 : CGFloat(now * Double(scrollSpeed)).truncatingRemainder(dividingBy: step)
            var path = Path()
            var gx: CGFloat = centerX.truncatingRemainder(dividingBy: step)
            while gx < canvasSize.width {
                path.move(to: CGPoint(x: gx, y: 40 * scale))
                path.addLine(to: CGPoint(x: gx, y: lineBottom))
                gx += step
            }
            var gy = top + offset
            while gy <= lineBottom {
                path.move(to: CGPoint(x: 0, y: gy))
                path.addLine(to: CGPoint(x: canvasSize.width, y: gy))
                gy += step
            }
            context.stroke(path, with: .color(AppColor.brown.opacity(0.10)), lineWidth: 0.7)
        }
        .mask(
            RadialGradient(
                colors: [.black, .clear],
                center: UnitPoint(x: 0.5, y: 0.5),
                startRadius: 30 * scale, endRadius: 210 * scale)
        )
        .frame(width: size.width, height: size.height)
    }

    // MARK: - Flat / sharp
    private func accidental(_ symbol: String, isActive: Bool) -> some View {
        Text(symbol)
            .font(.system(size: 30 * scale, weight: .semibold, design: .serif))
            .foregroundColor(isActive ? AppColor.accent : AppColor.brown.opacity(0.55))
            .accessibilityHidden(true)
    }

    // MARK: - Trace
    private func trace(now: TimeInterval) -> some View {
        Canvas { context, _ in
            var samples = history.filter { now - $0.time <= lifetime }
            if let cents = pitch?.cents {
                samples.append(TraceSample(time: now, cents: cents, segment: segment))
            }

            var path = Path()
            for run in Dictionary(grouping: samples, by: \.segment).values where run.count > 1 {
                let points = run.map { sample in
                    CGPoint(x: x(forCents: sample.cents),
                            y: markerY + CGFloat(now - sample.time) * scrollSpeed)
                }
                path.move(to: points[0])
                for index in 1..<points.count {
                    let previous = points[index - 1]
                    let current = points[index]
                    let mid = CGPoint(x: (previous.x + current.x) / 2, y: (previous.y + current.y) / 2)
                    path.addQuadCurve(to: mid, control: previous)
                }
                path.addLine(to: points[points.count - 1])
            }

            context.stroke(
                path,
                with: .linearGradient(
                    Gradient(colors: [AppColor.accent, AppColor.accent.opacity(0)]),
                    startPoint: CGPoint(x: 0, y: markerY),
                    endPoint: CGPoint(x: 0, y: lineBottom)),
                style: StrokeStyle(lineWidth: 3 * scale, lineCap: .round, lineJoin: .round)
            )
        }
        .frame(width: size.width, height: size.height)
        .allowsHitTesting(false)
    }

    // MARK: - Marker
    private var marker: some View {
        ZStack {
            if isInTune {
                Circle()
                    .fill(statusColor.opacity(0.4))
                    .frame(width: 70 * scale, height: 70 * scale)
                    .blur(radius: 12)
            }

            Circle()
                .fill(
                    pitch == nil
                        ? AnyShapeStyle(AppColor.track)
                        : (isInTune ? AnyShapeStyle(AppGradient.accent) : AnyShapeStyle(statusColor))
                )
                .frame(width: 44 * scale, height: 44 * scale)
                .shadow(color: AppColor.brown.opacity(0.25), radius: 6, y: 3)

            if isInTune {
                Image(systemName: "checkmark")
                    .font(.system(size: 19 * scale, weight: .bold))
                    .foregroundColor(AppColor.textOnAccent)
            } else if pitch != nil {
                Circle()
                    .fill(Color.white.opacity(0.9))
                    .frame(width: 9 * scale, height: 9 * scale)
            }
        }
    }

    // MARK: - Note readout
    @ViewBuilder
    private var noteReadout: some View {
        if let pitch {
            VStack(spacing: 2 * scale) {
                HStack(alignment: .firstTextBaseline, spacing: 3 * scale) {
                    Text(pitch.noteName)
                        .font(.akorioFixed(54 * scale, .bold))
                        .foregroundColor(AppColor.textPrimary)
                        .contentTransition(.numericText())
                    Text("\(pitch.octave)")
                        .font(.akorioFixed(18 * scale, .semibold))
                        .foregroundColor(AppColor.textSecondary)
                }
                HStack(spacing: 6 * scale) {
                    if isInTune {
                        Text("Akortta")
                            .foregroundColor(AppColor.accent)
                    } else {
                        Text("\(signedCents(pitch.cents)) sent")
                            .foregroundColor(AppColor.textSecondary)
                    }
                    Text("·")
                        .foregroundColor(AppColor.textTertiary)
                    Text(String(format: "%.1f Hz", pitch.frequency))
                        .foregroundColor(AppColor.textTertiary)
                }
                .font(.akorioFixed(14 * scale, .semibold))
                .monospacedDigit()
            }
        } else {
            Text("Bir tel çal")
                .font(.akorioFixed(17 * scale, .medium))
                .foregroundColor(AppColor.textTertiary)
        }
    }

    private func signedCents(_ value: Double) -> String {
        let rounded = Int(value.rounded())
        if rounded > 0 { return "+\(rounded)" }
        if rounded < 0 { return "\u{2212}\(-rounded)" }
        return "0"
    }
}

private struct TraceSample {
    let time: TimeInterval
    let cents: Double
    let segment: Int
}

#Preview {
    ZStack {
        AppBackground()
        VStack(spacing: 30) {
            TunerPitchView(pitch: nil, isInTune: false, statusColor: AppColor.textTertiary)
            TunerPitchView(pitch: NotePitch(frequency: 98.0), isInTune: true, statusColor: AppColor.accent)
        }
    }
}
