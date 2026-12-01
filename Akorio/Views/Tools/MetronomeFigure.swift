//
//  MetronomeFigure.swift
//  Akorio
//

import SwiftUI

/// A wooden pyramid metronome. The rod swings like a mechanical one: it
/// reaches an end of its arc exactly on each click, then travels to the
/// other end during the beat. The weight slides down the rod as the tempo
/// goes up.
struct MetronomeFigure: View {
    let metronome: ClickMetronome

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let maxAngle: Double = 24

    var body: some View {
        TimelineView(.animation(paused: !metronome.isPlaying)) { context in
            figure(angle: angle(at: context.date))
        }
        .accessibilityHidden(true)
    }

    /// Rod angle in degrees: -maxAngle (left) .. +maxAngle (right).
    private func angle(at date: Date) -> Double {
        guard metronome.isPlaying else { return 0 }

        // On the first click the rod is at the left end, then they alternate.
        let side: Double = metronome.tickCount % 2 == 1 ? -1 : 1
        if reduceMotion { return side * maxAngle }

        let interval = max(metronome.tickInterval, 0.05)
        let phase = min(1, max(0, date.timeIntervalSince(metronome.lastTickDate) / interval))
        // Cosine easing: slow at the ends, fastest in the middle.
        return side * maxAngle * cos(.pi * phase)
    }

    private func figure(angle: Double) -> some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            let h = proxy.size.height
            let pivotY = h * 0.80
            let rodLength = h * 0.70

            ZStack {
                // Body: no outline; rounded corners come from stroking the
                // inset shape with the same gradient and a round join.
                softPyramid(
                    topInset: 0.30, radius: 14,
                    colors: [Color(hex: 0xF4BC8D), Color(hex: 0xE8965A)]
                )
                .frame(width: w, height: h * 0.90)
                .position(x: w / 2, y: h * 0.45)
                .shadow(color: AppColor.brown.opacity(0.22), radius: 18, y: 10)

                // Face panel
                softPyramid(
                    topInset: 0.36, radius: 10,
                    colors: [Color(hex: 0xFBEBD9), Color(hex: 0xF1D3B1)]
                )
                .frame(width: w * 0.70, height: h * 0.74)
                .position(x: w / 2, y: h * 0.07 + h * 0.37)

                // Scale ticks
                VStack(spacing: h * 0.035) {
                    ForEach(0..<12, id: \.self) { index in
                        Capsule()
                            .fill(Color(hex: 0x8A4B24).opacity(0.40))
                            .frame(width: index % 3 == 0 ? w * 0.09 : w * 0.05, height: 2)
                    }
                }
                .position(x: w / 2, y: h * 0.40)

                // Base
                RoundedRectangle(cornerRadius: h * 0.08, style: .continuous)
                    .fill(LinearGradient(
                        colors: [Color(hex: 0xC27A45), Color(hex: 0x8E5128)],
                        startPoint: .top, endPoint: .bottom))
                    .frame(width: w * 1.02, height: h * 0.16)
                    .position(x: w / 2, y: h * 0.92)
                    .shadow(color: AppColor.brown.opacity(0.22), radius: 14, y: 8)

                Image(systemName: "guitars.fill")
                    .font(.system(size: h * 0.075))
                    .foregroundColor(Color(hex: 0xF4D9BC))
                    .position(x: w / 2, y: h * 0.92)

                // Rod with the sliding weight, rotating around its foot
                rod(length: rodLength, width: w)
                    .rotationEffect(.degrees(angle), anchor: .bottom)
                    .position(x: w / 2, y: pivotY - rodLength / 2)

                Circle()
                    .fill(Color(hex: 0x4A2A17))
                    .frame(width: w * 0.06, height: w * 0.06)
                    .position(x: w / 2, y: pivotY)
            }
        }
        .aspectRatio(0.78, contentMode: .fit)
    }

    /// A trapezoid with rounded corners, filled with a vertical gradient.
    private func softPyramid(topInset: CGFloat, radius: CGFloat, colors: [Color]) -> some View {
        let gradient = LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
        return ZStack {
            PyramidShape(topInset: topInset)
                .fill(gradient)
                .padding(radius / 2)
            PyramidShape(topInset: topInset)
                .stroke(gradient, style: StrokeStyle(lineWidth: radius, lineJoin: .round))
                .padding(radius / 2)
        }
    }

    private func rod(length: CGFloat, width: CGFloat) -> some View {
        // Low tempo: weight near the top. High tempo: near the foot.
        let range = Double(ClickMetronome.bpmRange.upperBound - ClickMetronome.bpmRange.lowerBound)
        let fraction = Double(metronome.bpm - ClickMetronome.bpmRange.lowerBound) / range
        let weightCentre = length * (0.14 + 0.62 * fraction)

        return ZStack(alignment: .top) {
            Capsule()
                .fill(Color(hex: 0x4A2A17))
                .frame(width: width * 0.028, height: length)
                .frame(maxWidth: .infinity)

            RoundedRectangle(cornerRadius: 5)
                .fill(AppGradient.accent)
                .frame(width: width * 0.15, height: length * 0.12)
                .shadow(color: .black.opacity(0.25), radius: 3, y: 2)
                .offset(y: weightCentre - length * 0.06)
        }
        .frame(width: width * 0.3, height: length)
    }
}

/// A trapezoid: narrow at the top, full width at the bottom.
private struct PyramidShape: Shape {
    /// Inset of each top corner, as a fraction of the width.
    let topInset: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + rect.width * topInset, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - rect.width * topInset, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

private extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

#Preview {
    MetronomeFigure(metronome: ClickMetronome())
        .frame(height: 320)
        .padding()
        .background(AppBackground())
}
