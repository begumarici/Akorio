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

    @State private var history: [Double] = []
    private let maxSamples = 48

    private var size: CGSize { CGSize(width: 350 * scale, height: 300 * scale) }
    private var centerX: CGFloat { size.width / 2 }
    private var markerY: CGFloat { 92 * scale }
    private var lineBottom: CGFloat { 254 * scale }
    private var halfRange: CGFloat { size.width / 2 - 44 * scale }

    private var cents: Double { pitch?.cents ?? 0 }
    private var isFlat: Bool { (pitch?.cents ?? 0) < -5 }
    private var isSharp: Bool { (pitch?.cents ?? 0) > 5 }

    private func x(forCents value: Double) -> CGFloat {
        centerX + CGFloat(max(-50, min(50, value)) / 50) * halfRange
    }

    var body: some View {
        ZStack {
            grid

            Rectangle()
                .fill(LinearGradient(
                    colors: [AppColor.accent.opacity(0), AppColor.accent],
                    startPoint: .top, endPoint: .init(x: 0.5, y: 0.35)))
                .frame(width: 2 * scale, height: lineBottom)
                .position(x: centerX, y: lineBottom / 2)

            accidental("♭", isActive: isFlat)
                .position(x: 34 * scale, y: 30 * scale)
            accidental("♯", isActive: isSharp)
                .position(x: size.width - 34 * scale, y: 30 * scale)

            trace

            marker
                .position(x: x(forCents: cents), y: markerY)

            notePill
                .position(x: centerX, y: lineBottom + 8 * scale)
        }
        .frame(width: size.width, height: size.height)
        .akorioAnimation(.spring(response: 0.25, dampingFraction: 0.8), value: cents)
        .akorioAnimation(.spring(response: 0.25, dampingFraction: 1.0), value: isInTune)
        .onChange(of: pitch?.cents) { _, new in
            guard let new else {
                history.removeAll()
                return
            }
            history.append(new)
            if history.count > maxSamples { history.removeFirst(history.count - maxSamples) }
        }
        .onChange(of: noteKey) { _, _ in history.removeAll() }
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
    private var grid: some View {
        Canvas { context, canvasSize in
            let step = 22 * scale
            var path = Path()
            var gx: CGFloat = centerX.truncatingRemainder(dividingBy: step)
            while gx < canvasSize.width {
                path.move(to: CGPoint(x: gx, y: 40 * scale))
                path.addLine(to: CGPoint(x: gx, y: lineBottom))
                gx += step
            }
            var gy: CGFloat = 40 * scale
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
    private var trace: some View {
        Canvas { context, _ in
            guard history.count > 1 else { return }
            let step = (lineBottom - markerY) / CGFloat(maxSamples - 1)
            let points = history.reversed().enumerated().map { index, value in
                CGPoint(x: x(forCents: value), y: markerY + CGFloat(index) * step)
            }

            var path = Path()
            path.move(to: points[0])
            for index in 1..<points.count {
                let previous = points[index - 1]
                let current = points[index]
                let mid = CGPoint(x: (previous.x + current.x) / 2, y: (previous.y + current.y) / 2)
                path.addQuadCurve(to: mid, control: previous)
            }
            path.addLine(to: points[points.count - 1])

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

    // MARK: - Note pill
    private var notePill: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 2 * scale) {
                Text(pitch?.noteName ?? "–")
                    .font(.akorioFixed(30 * scale, .bold))
                    .foregroundColor(AppColor.textPrimary)
                    .contentTransition(.numericText())
                if let octave = pitch?.octave {
                    Text("\(octave)")
                        .font(.akorioFixed(13 * scale, .semibold))
                        .foregroundColor(AppColor.textSecondary)
                }
            }
            Text(pitch.map { String(format: "%.1f Hz", $0.frequency) } ?? "—")
                .font(.akorioFixed(13 * scale, .medium))
                .foregroundColor(AppColor.textSecondary)
        }
        .frame(width: 150 * scale, height: 62 * scale)
        .background(
            Capsule()
                .fill(AppColor.surface)
                .shadow(color: AppColor.brown.opacity(0.15), radius: 10, y: 4)
        )
    }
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
