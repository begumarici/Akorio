//
//  FingerFretboardView.swift
//  Akorio
//

import SwiftUI

/// A slice of the neck covering every fret the exercise uses. While playing it shows
/// only the note to play now and, faintly, the next one; otherwise the whole shape.
struct FingerFretboardView: View {
    let exercise: FingerExercise
    var activeNoteIndex: Int?

    private static let stringNames = ["e", "B", "G", "D", "A", "E"]
    private static let labelWidth: CGFloat = 18
    private static let headerHeight: CGFloat = 20
    private static let stringSpacing: CGFloat = 30
    private static let dotSize: CGFloat = 28

    private var frets: ClosedRange<Int> {
        let used = exercise.notes.map(\.fret)
        return (used.min() ?? 1)...(used.max() ?? 1)
    }

    private var boardHeight: CGFloat { Self.stringSpacing * 5 + Self.dotSize }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                Color.clear.frame(width: Self.labelWidth)
                ForEach(Array(frets), id: \.self) { fret in
                    Text(verbatim: "\(fret)")
                        .font(.akorio(12, .semibold))
                        .foregroundColor(AppColor.textTertiary)
                        .frame(maxWidth: .infinity)
                }
            }
            .frame(height: Self.headerHeight)

            HStack(spacing: 0) {
                VStack(spacing: 0) {
                    ForEach(Self.stringNames, id: \.self) { name in
                        Text(verbatim: name)
                            .font(.akorio(12, .semibold))
                            .foregroundColor(AppColor.textTertiary)
                            .frame(height: Self.stringSpacing)
                    }
                }
                .frame(width: Self.labelWidth, height: boardHeight)

                GeometryReader { proxy in
                    board(size: proxy.size)
                }
                .frame(height: boardHeight)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: exercise.title))
    }

    private func board(size: CGSize) -> some View {
        let fretWidth = size.width / CGFloat(frets.count)
        let stringY = { (string: Int) in Self.dotSize / 2 + CGFloat(string - 1) * Self.stringSpacing }
        let noteX = { (fret: Int) in (CGFloat(fret - frets.lowerBound) + 0.5) * fretWidth }

        return ZStack(alignment: .topLeading) {
            Path { path in
                for string in 1...6 {
                    path.move(to: CGPoint(x: 0, y: stringY(string)))
                    path.addLine(to: CGPoint(x: size.width, y: stringY(string)))
                }
            }
            .stroke(AppColor.stroke, lineWidth: 1)

            Path { path in
                for index in 0...frets.count {
                    let x = CGFloat(index) * fretWidth
                    path.move(to: CGPoint(x: x, y: stringY(1)))
                    path.addLine(to: CGPoint(x: x, y: stringY(6)))
                }
            }
            .stroke(AppColor.textTertiary.opacity(0.6), lineWidth: 1.5)

            ForEach(Array(dots.enumerated()), id: \.offset) { _, dot in
                dotView(dot)
                    .position(x: noteX(dot.note.fret), y: stringY(dot.note.string))
            }
        }
    }

    private enum DotStyle {
        case shape
        case active
        case next
    }

    private struct Dot {
        let note: FingerNote
        let style: DotStyle
    }

    private var dots: [Dot] {
        guard let activeNoteIndex, exercise.notes.indices.contains(activeNoteIndex) else {
            var seen = Set<[Int]>()
            return exercise.notes
                .filter { seen.insert([$0.string, $0.fret]).inserted }
                .map { Dot(note: $0, style: .shape) }
        }
        let next = exercise.notes[(activeNoteIndex + 1) % exercise.notes.count]
        let active = exercise.notes[activeNoteIndex]
        let isSameSpot = next.string == active.string && next.fret == active.fret
        return (isSameSpot ? [] : [Dot(note: next, style: .next)]) + [Dot(note: active, style: .active)]
    }

    @ViewBuilder
    private func dotView(_ dot: Dot) -> some View {
        let label = Text(verbatim: "\(dot.note.finger)")
            .font(.akorio(14, .bold))
            .frame(width: Self.dotSize, height: Self.dotSize)

        switch dot.style {
        case .active:
            label
                .foregroundColor(AppColor.textOnAccent)
                .background(Circle().fill(AppGradient.accent))
                .overlay(alignment: .topTrailing) {
                    if let symbol = dot.note.technique.symbol {
                        Text(verbatim: symbol)
                            .font(.akorio(11, .bold))
                            .foregroundColor(AppColor.accentText)
                            .offset(x: 10, y: -8)
                    }
                }
        case .next:
            label
                .foregroundColor(AppColor.accentText.opacity(0.7))
                .background(Circle().fill(AppColor.accentSoft))
        case .shape:
            label
                .foregroundColor(AppColor.accentText)
                .background(Circle().fill(AppColor.accentSoft))
        }
    }
}

/// A small picture of the exercise's shape for list rows: the same slice of the neck, dots only.
/// Drawn for a dark, neck-coloured tile.
struct FingerFretboardThumbnail: View {
    let exercise: FingerExercise

    var body: some View {
        Canvas { context, size in
            let used = exercise.notes.map(\.fret)
            let first = used.min() ?? 1
            let fretCount = (used.max() ?? 1) - first + 1
            let fretWidth = size.width / CGFloat(fretCount)
            let stringGap = size.height / 6
            let stringY = { (string: Int) in stringGap * (CGFloat(string) - 0.5) }

            var grid = Path()
            for string in 1...6 {
                grid.move(to: CGPoint(x: 0, y: stringY(string)))
                grid.addLine(to: CGPoint(x: size.width, y: stringY(string)))
            }
            for index in 0...fretCount {
                let x = CGFloat(index) * fretWidth
                grid.move(to: CGPoint(x: x, y: stringY(1)))
                grid.addLine(to: CGPoint(x: x, y: stringY(6)))
            }
            context.stroke(grid, with: .color(AppColor.accentText.opacity(0.3)), lineWidth: 1)

            let radius = min(stringGap, fretWidth) * 0.38
            for note in exercise.notes {
                let center = CGPoint(x: (CGFloat(note.fret - first) + 0.5) * fretWidth, y: stringY(note.string))
                let dot = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
                context.fill(dot, with: .color(AppColor.accent))
            }
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    ZStack {
        AppBackground()
        if let exercise = FingerExerciseCatalog.exercise(id: "spider-1") {
            VStack(spacing: AppSpacing.md) {
                FingerFretboardView(exercise: exercise)
                FingerFretboardView(exercise: exercise, activeNoteIndex: 0)
            }
            .appCard()
            .padding(AppSpacing.screenMargin)
        }
    }
}
