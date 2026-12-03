//
//  GuitarHeadstockView.swift
//  Akorio
//
//  Created by Begüm Arıcı on 1.08.2026.
//

import SwiftUI

/// A stylized guitar headstock, viewed from the front — the side where the
/// strings actually run: each string starts at its tuning peg, converges at
/// the nut, then continues down along the neck in correct fretboard order
/// (low E far left, high E far right), the same way it crosses on a real
/// headstock. Purely illustrative/reactive; the pegs aren't tappable — the
/// mic already tells you which string you're on.
struct GuitarHeadstockView: View {
    let activeString: GuitarString?
    let statusColor: Color
    var lockedStrings: Set<GuitarString> = []

    var scale: CGFloat = 1

    private var canvasSize: CGSize { CGSize(width: 350 * scale, height: 378 * scale) }
    private var headstockRect: CGRect { CGRect(x: 105 * scale, y: 14 * scale, width: 140 * scale, height: 285 * scale) }
    private var neckWidth: CGFloat { 94 * scale }
    private var pegRowYs: [CGFloat] { [85, 145, 205].map { $0 * scale } }
    private let fretboardOrder: [GuitarString] = [.e2, .a2, .d3, .g3, .b3, .e4]

    private var nutPoint: CGPoint { CGPoint(x: headstockRect.midX, y: headstockRect.maxY) }


    private func isHighlighted(_ string: GuitarString) -> Bool {
        string == activeString || lockedStrings.contains(string)
    }

    private func highlightColor(for string: GuitarString) -> Color {
        lockedStrings.contains(string) ? AppColor.accent : statusColor
    }

    private var neckRect: CGRect {
        CGRect(
            x: headstockRect.midX - neckWidth / 2, y: headstockRect.maxY,
            width: neckWidth, height: canvasSize.height - headstockRect.maxY
        )
    }

    /// Each string's x once it's past the nut, in correct fretboard order
    /// (low E far left, high E far right) — independent of which side its
    /// tuning peg is on.
    private func fretboardX(for string: GuitarString) -> CGFloat {
        let index = fretboardOrder.firstIndex(of: string) ?? 0
        let spacing: CGFloat = 14 * scale
        let span = spacing * CGFloat(fretboardOrder.count - 1)
        return headstockRect.midX - span / 2 + CGFloat(index) * spacing
    }

    private let postInsets: [CGFloat] = [23, 24, 22]

    private func pegAnchor(isLeft: Bool, row: Int) -> CGPoint {
        let inset = postInsets[row] * scale
        return CGPoint(
            x: isLeft ? headstockRect.minX + inset : headstockRect.maxX - inset,
            y: pegRowYs[row]
        )
    }

    private func noteLabelCenter(isLeft: Bool, row: Int) -> CGPoint {
        let margin = labelDiameter / 2 + 3 * scale
        return CGPoint(
            x: isLeft ? margin : canvasSize.width - margin,
            y: pegRowYs[row]
        )
    }

    private var knobSize: CGSize { CGSize(width: 50 * scale, height: 42 * scale) }
    private var labelDiameter: CGFloat { 42 * scale }

    /// Wood edge per peg row; keep in step with `HeadstockShape.side`.
    private let edgeInsets: [CGFloat] = [6, 12.5, 9]
    private let shaftTuck: CGFloat = 6

    private func pegButtonCenter(isLeft: Bool, row: Int) -> CGPoint {
        let tipInset = (edgeInsets[row] + shaftTuck) * scale
        let tipX = isLeft ? headstockRect.minX + tipInset : headstockRect.maxX - tipInset
        let half = knobSize.width / 2
        return CGPoint(x: isLeft ? tipX - half : tipX + half, y: pegRowYs[row])
    }


    var body: some View {
        ZStack {
            ForEach(pegLayout, id: \.0.id) { string, isLeft, row in
                pegButton(for: string, isLeft: isLeft)
                    .position(pegButtonCenter(isLeft: isLeft, row: row))
            }

            // Neck, headstock, and strings all drawn in one Canvas pass so
            // their coordinates share one unambiguous space and the draw
            // order is exact: neck, then headstock wood, then the strings
            // laid across both — on a real front-view headstock the strings
            // are visible against the wood, not hidden underneath it.
            Canvas { context, _ in
                drawNeck(in: &context)
                drawHeadstock(in: &context)
                for (string, isLeft, row) in pegLayout {
                    drawString(string, isLeft: isLeft, row: row, in: &context)
                }
            }
            .frame(width: canvasSize.width, height: canvasSize.height)

            ForEach(pegLayout, id: \.0.id) { string, isLeft, row in
                pegPost(string: string)
                    .position(pegAnchor(isLeft: isLeft, row: row))
                noteLabel(for: string)
                    .position(noteLabelCenter(isLeft: isLeft, row: row))
            }

            GuitarGlyph()
                .fill(AppColor.brown.opacity(0.6))
                .frame(width: 18 * scale, height: 26 * scale)
                .rotationEffect(.degrees(40))
                .position(x: headstockRect.midX, y: headstockRect.minY + 44 * scale)
                .accessibilityHidden(true)
        }
        .frame(width: canvasSize.width, height: canvasSize.height)
    }

    private var pegLayout: [(GuitarString, Bool, Int)] {
        GuitarString.leftPegs.enumerated().map { ($1, true, $0) }
            + GuitarString.rightPegs.enumerated().map { ($1, false, $0) }
    }

    private func coilExit(from centre: CGPoint, toward target: CGPoint, string: GuitarString, isLeft: Bool) -> CGPoint {
        let radius = (washerDiameter + 3 * coilWidth(for: string)) / 2
        let dx = target.x - centre.x
        let dy = target.y - centre.y
        let distance = hypot(dx, dy)
        guard distance > radius else { return centre }
        let toTarget = atan2(dy, dx)
        let spread = acos(radius / distance)
        let sideAngle = isLeft ? toTarget - spread : toTarget + spread
        // Tuned with the post insets and string spacing so strings never touch.
        let angle = sideAngle * 0.75 + (.pi / 2) * 0.25
        return CGPoint(x: centre.x + radius * cos(angle), y: centre.y + radius * sin(angle))
    }

    private var washerDiameter: CGFloat { 15 * scale }

    private func coilWidth(for string: GuitarString) -> CGFloat {
        max(0.9, string.thickness * 0.6) * scale
    }

    private func drawString(_ string: GuitarString, isLeft: Bool, row: Int, in context: inout GraphicsContext) {
        let anchor = pegAnchor(isLeft: isLeft, row: row)
        let x = fretboardX(for: string)
        let isActive = isHighlighted(string)

        var headPath = Path()
        let nutTarget = CGPoint(x: x, y: nutPoint.y)
        headPath.move(to: coilExit(from: anchor, toward: nutTarget, string: string, isLeft: isLeft))
        headPath.addLine(to: CGPoint(x: x, y: nutPoint.y))

        var neckPath = Path()
        neckPath.move(to: CGPoint(x: x, y: nutPoint.y))
        neckPath.addLine(to: CGPoint(x: x, y: canvasSize.height))

        let width = (string.thickness + (isActive ? 0.9 : 0)) * scale
        let color = isActive ? highlightColor(for: string) : string.metalColor
        for (index, path) in [headPath, neckPath].enumerated() {
            if index == 1 {
                let shadow = path.applying(CGAffineTransform(translationX: 1.3 * scale, y: 0.4 * scale))
                context.stroke(shadow, with: .color(Color.black.opacity(0.35)), lineWidth: width + 0.6 * scale)
            }
            context.stroke(path, with: .color(AppColor.brown.opacity(0.28)), lineWidth: width + 1.4 * scale)
            context.stroke(path, with: .color(color), lineWidth: width)
            if string.isWound {
                context.stroke(
                    path,
                    with: .color(AppColor.brown.opacity(0.35)),
                    style: StrokeStyle(lineWidth: width, dash: [0.8 * scale, 1.1 * scale])
                )
            }
            context.stroke(path, with: .color(Color.white.opacity(0.55)), lineWidth: max(0.5, width * 0.28))
        }
    }

    private func drawNeck(in context: inout GraphicsContext) {
        let board = neckRect
        let cream = Color(red: 0.96, green: 0.91, blue: 0.82)

        let wood = Gradient(colors: [
            Color(red: 0.62, green: 0.38, blue: 0.22),
            Color(red: 0.53, green: 0.31, blue: 0.18),
        ])
        context.fill(
            Path(board),
            with: .linearGradient(wood, startPoint: CGPoint(x: board.midX, y: board.minY), endPoint: CGPoint(x: board.midX, y: board.maxY))
        )

        let streaks = 20
        for i in 0..<streaks {
            let noise = abs(sin(Double(i) * 12.9898) * 43758.5453).truncatingRemainder(dividingBy: 1)
            let x = board.minX + board.width * (CGFloat(i) + 0.5) / CGFloat(streaks)
            var streak = Path()
            streak.move(to: CGPoint(x: x, y: board.minY))
            streak.addLine(to: CGPoint(x: x, y: board.maxY))
            let tint: Color = i % 2 == 0 ? .white : .black
            context.stroke(streak, with: .color(tint.opacity(0.04 + 0.07 * noise)), lineWidth: 1 * scale)
        }

        do {
            let y = board.minY + board.height * 0.74
            var fret = Path()
            fret.move(to: CGPoint(x: board.minX, y: y))
            fret.addLine(to: CGPoint(x: board.maxX, y: y))
            context.stroke(fret, with: .color(Color.black.opacity(0.35)), lineWidth: 4.2 * scale)
            context.stroke(fret, with: .color(Color(white: 0.72)), lineWidth: 3.2 * scale)
            context.stroke(fret, with: .color(Color(white: 0.96)), lineWidth: 1.1 * scale)
        }

        let nut = CGRect(x: neckRect.minX, y: neckRect.minY - 3 * scale, width: neckRect.width, height: 10 * scale)
        context.fill(
            Path(roundedRect: nut, cornerRadius: 2 * scale),
            with: .linearGradient(
                Gradient(colors: [Color.white.opacity(0.9), cream, Color(red: 0.88, green: 0.80, blue: 0.68)]),
                startPoint: CGPoint(x: nut.midX, y: nut.minY), endPoint: CGPoint(x: nut.midX, y: nut.maxY))
        )
    }

    private func drawHeadstock(in context: inout GraphicsContext) {
        let woodRect = headstockRect
        let wood = HeadstockShape(rect: woodRect).path(in: woodRect)

        let gradient = Gradient(colors: [
            Color(red: 0.95, green: 0.78, blue: 0.58),
            Color(red: 0.92, green: 0.68, blue: 0.45),
        ])
        context.drawLayer { layer in
            layer.addFilter(.shadow(color: AppColor.brown.opacity(0.22), radius: 8, x: 0, y: 3))
            layer.fill(
                wood,
                with: .linearGradient(gradient, startPoint: CGPoint(x: woodRect.midX, y: woodRect.minY), endPoint: CGPoint(x: woodRect.midX, y: woodRect.maxY))
            )
        }

        context.drawLayer { layer in
            layer.clip(to: wood)
            let streaks = 26
            for i in 0..<streaks {
                let noise = abs(sin(Double(i) * 7.31 + 1.7) * 9871.13).truncatingRemainder(dividingBy: 1)
                let x = woodRect.minX + woodRect.width * (CGFloat(i) + 0.5) / CGFloat(streaks)
                var streak = Path()
                streak.move(to: CGPoint(x: x, y: woodRect.minY))
                streak.addLine(to: CGPoint(x: x + (CGFloat(noise) - 0.5) * 3 * scale, y: woodRect.maxY))
                let tint: Color = i % 2 == 0 ? .white : AppColor.brown
                layer.stroke(streak, with: .color(tint.opacity(0.05 + 0.08 * noise)), lineWidth: 1 * scale)
            }
        }
    }

    private func pegPost(string: GuitarString) -> some View {
        let isActive = isHighlighted(string)
        let wire = isActive ? highlightColor(for: string) : string.metalColor
        let lineWidth = coilWidth(for: string)

        let washer = washerDiameter
        return ZStack {
            Circle()
                .stroke(wire, lineWidth: lineWidth)
                .frame(width: washer + lineWidth, height: washer + lineWidth)
            Circle()
                .stroke(wire.opacity(0.9), lineWidth: lineWidth)
                .frame(width: washer + 3 * lineWidth, height: washer + 3 * lineWidth)

            Circle()
                .fill(RadialGradient(
                    colors: [Color(white: 0.97), Color(white: 0.60)],
                    center: .topLeading, startRadius: 0, endRadius: 18 * scale))
                .frame(width: washer, height: washer)
                .shadow(color: AppColor.brown.opacity(0.3), radius: 2 * scale, y: 1 * scale)
            Circle()
                .fill(AppColor.brown.opacity(0.8))
                .frame(width: 5 * scale, height: 5 * scale)
        }
        .akorioAnimation(.spring(response: 0.25, dampingFraction: 1.0), value: isActive)
    }

    private func noteLabel(for string: GuitarString) -> some View {
        let isActive = isHighlighted(string)
        let color = highlightColor(for: string)

        return HStack(alignment: .firstTextBaseline, spacing: 1 * scale) {
            Text(string.noteName)
                .font(.akorioFixed(22 * scale, .bold))
            Text("\(string.octave)")
                .font(.akorioFixed(11 * scale, .semibold))
                .opacity(0.65)
        }
        .foregroundColor(isActive ? AppColor.textOnAccent : AppColor.brown)
        .frame(width: labelDiameter, height: labelDiameter)
        .background(
            Circle()
                .fill(isActive ? AnyShapeStyle(color) : AnyShapeStyle(AppColor.surface))
                .shadow(color: AppColor.brown.opacity(isActive ? 0.0 : 0.15), radius: 6, y: 3)
                .shadow(color: color.opacity(isActive ? 0.45 : 0), radius: 8)
        )
        .akorioAnimation(.spring(response: 0.25, dampingFraction: 1.0), value: isActive)
        .accessibilityLabel(Text(verbatim: "\(string.noteName)\(string.octave)"))
    }

    private func pegButton(for string: GuitarString, isLeft: Bool) -> some View {
        let isActive = isHighlighted(string)
        let color = highlightColor(for: string)

        return TuningKnobShape(pointsRight: isLeft)
            .fill(LinearGradient(
                stops: [
                    .init(color: Color(white: 0.97), location: 0),
                    .init(color: Color(white: 0.80), location: 0.45),
                    .init(color: Color(white: 0.62), location: 0.62),
                    .init(color: Color(white: 0.78), location: 1),
                ],
                startPoint: .top, endPoint: .bottom))
            .shadow(color: AppColor.brown.opacity(0.3), radius: 4, y: 2)
            .shadow(color: color.opacity(isActive ? 0.55 : 0), radius: 7)
            .frame(width: knobSize.width, height: knobSize.height)
            .akorioAnimation(.spring(response: 0.25, dampingFraction: 1.0), value: isActive)
            .accessibilityHidden(true)
    }
}

private extension GuitarString {
    var isWound: Bool { self == .e2 || self == .a2 || self == .d3 }

    var thickness: CGFloat {
        switch self {
        case .e2: 3.4
        case .a2: 2.8
        case .d3: 2.2
        case .g3: 1.6
        case .b3: 1.3
        case .e4: 1.0
        }
    }

    var metalColor: Color {
        isWound
            ? Color(red: 0.84, green: 0.66, blue: 0.40)
            : Color(red: 0.93, green: 0.93, blue: 0.94)
    }
}

private struct GuitarGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        func ellipse(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
            Path(ellipseIn: CGRect(
                x: rect.minX + rect.width * (cx - rx), y: rect.minY + rect.height * (cy - ry),
                width: rect.width * rx * 2, height: rect.height * ry * 2))
        }
        func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> Path {
            Path(roundedRect: CGRect(
                x: rect.minX + rect.width * x, y: rect.minY + rect.height * y,
                width: rect.width * w, height: rect.height * h), cornerRadius: rect.width * 0.05)
        }
        var path = Path()
        path.addPath(ellipse(0.5, 0.76, 0.5, 0.24))
        path.addPath(ellipse(0.5, 0.52, 0.36, 0.17))
        path.addPath(box(0.42, 0.06, 0.16, 0.5))
        path.addPath(box(0.34, 0.0, 0.32, 0.14))
        return path
    }
}

private struct TuningKnobShape: Shape {
    let pointsRight: Bool

    func path(in rect: CGRect) -> Path {
        let h = rect.height
        let headWidth = h * 0.72
        let midY = rect.midY

        var path = Path()

        let head = CGRect(x: rect.minX, y: rect.minY, width: headWidth, height: h)
        path.addPath(
            UnevenRoundedRectangle(
                cornerRadii: .init(
                    topLeading: headWidth * 0.5, bottomLeading: headWidth * 0.5,
                    bottomTrailing: headWidth * 0.28, topTrailing: headWidth * 0.28),
                style: .continuous
            ).path(in: head)
        )

        let collar = CGRect(x: head.maxX - 1, y: midY - h * 0.16, width: h * 0.12, height: h * 0.32)
        path.addPath(RoundedRectangle(cornerRadius: collar.width / 3).path(in: collar))

        let shaftHeight = h * 0.15
        let shaft = CGRect(x: collar.maxX - 1, y: midY - shaftHeight / 2, width: rect.maxX - collar.maxX + 1, height: shaftHeight)
        path.addPath(RoundedRectangle(cornerRadius: shaftHeight / 2).path(in: shaft))

        guard !pointsRight else { return path }
        let mirror = CGAffineTransform(scaleX: -1, y: 1)
            .translatedBy(x: -(rect.minX + rect.maxX), y: 0)
        return path.applying(mirror)
    }
}

private struct HeadstockShape: Shape {
    let rect: CGRect

    static let shoulderV: CGFloat = 0.15
    /// Makes the bottom as wide as the neck.
    static let nutInset: CGFloat = (140 - 94) / 2 / 140

    private static let side: [CGPoint] = [
        CGPoint(x: 0, y: shoulderV),
        CGPoint(x: 0.012, y: 0.19),
        CGPoint(x: 0.035, y: 0.24),
        CGPoint(x: 0.060, y: 0.30),
        CGPoint(x: 0.080, y: 0.37),
        CGPoint(x: 0.090, y: 0.46),
        CGPoint(x: 0.088, y: 0.55),
        CGPoint(x: 0.075, y: 0.64),
        CGPoint(x: 0.050, y: 0.72),
        CGPoint(x: 0.022, y: 0.78),
        CGPoint(x: 0.008, y: 0.797),
        CGPoint(x: 0, y: 0.81),
        CGPoint(x: 0.010, y: 0.824),
        CGPoint(x: 0.045, y: 0.85),
        CGPoint(x: 0.090, y: 0.885),
        CGPoint(x: 0.125, y: 0.92),
        CGPoint(x: 0.150, y: 0.955),
        CGPoint(x: nutInset, y: 1),
    ]

    func path(in _: CGRect) -> Path {
        func map(_ p: CGPoint, mirrored: Bool = false) -> CGPoint {
            CGPoint(
                x: rect.minX + rect.width * (mirrored ? 1 - p.x : p.x),
                y: rect.minY + rect.height * p.y
            )
        }

        func addSmooth(_ points: [CGPoint], mirrored: Bool, to path: inout Path) {
            for i in 0..<(points.count - 1) {
                let p0 = points[max(i - 1, 0)]
                let p1 = points[i]
                let p2 = points[i + 1]
                let p3 = points[min(i + 2, points.count - 1)]
                let c1 = CGPoint(x: p1.x + (p2.x - p0.x) / 6, y: p1.y + (p2.y - p0.y) / 6)
                let c2 = CGPoint(x: p2.x - (p3.x - p1.x) / 6, y: p2.y - (p3.y - p1.y) / 6)
                path.addCurve(
                    to: map(p2, mirrored: mirrored),
                    control1: map(c1, mirrored: mirrored),
                    control2: map(c2, mirrored: mirrored)
                )
            }
        }

        var path = Path()
        path.move(to: map(Self.side[Self.side.count - 1]))
        addSmooth(Self.side.reversed(), mirrored: false, to: &path)
        path.addCurve(
            to: map(CGPoint(x: 0.10, y: 0.075)),
            control1: map(CGPoint(x: 0, y: 0.105)),
            control2: map(CGPoint(x: 0.04, y: 0.085))
        )
        path.addCurve(
            to: map(CGPoint(x: 0.5, y: 0)),
            control1: map(CGPoint(x: 0.22, y: 0.045)),
            control2: map(CGPoint(x: 0.34, y: 0))
        )
        path.addCurve(
            to: map(CGPoint(x: 0.10, y: 0.075), mirrored: true),
            control1: map(CGPoint(x: 0.34, y: 0), mirrored: true),
            control2: map(CGPoint(x: 0.22, y: 0.045), mirrored: true)
        )
        path.addCurve(
            to: map(CGPoint(x: 0, y: Self.shoulderV), mirrored: true),
            control1: map(CGPoint(x: 0.04, y: 0.085), mirrored: true),
            control2: map(CGPoint(x: 0, y: 0.105), mirrored: true)
        )
        addSmooth(Self.side, mirrored: true, to: &path)
        path.closeSubpath()
        return path
    }
}

#Preview {
    ZStack {
        AppBackground()
        GuitarHeadstockView(
            activeString: .a2,
            statusColor: AppColor.accent,
            lockedStrings: [.e2, .d3]
        )
    }
}
