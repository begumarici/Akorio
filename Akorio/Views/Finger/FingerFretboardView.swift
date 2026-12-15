//
//  FingerFretboardView.swift
//  Akorio
//

import SwiftUI

/// A slice of the neck covering every fret the exercise uses. While playing it shows
/// only the note to play now and, faintly, the next one; otherwise the whole shape with
/// the opening hand position picked out.
struct FingerFretboardView: View {
    let exercise: FingerExercise
    var activeNoteIndex: Int?

    private static let stringNames = ["e", "B", "G", "D", "A", "E"]
    private static let labelWidth: CGFloat = 18
    private static let headerHeight: CGFloat = 20
    private static let stringSpacing: CGFloat = 30
    private static let dotSize: CGFloat = 28
    private static let boardInset: CGFloat = 8

    private var frets: ClosedRange<Int> {
        let used = exercise.notes.map(\.fret)
        return (used.min() ?? 1)...(used.max() ?? 1)
    }

    private var boardHeight: CGFloat { Self.stringSpacing * 5 + Self.dotSize + Self.boardInset * 2 }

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
                .background(
                    RoundedRectangle(cornerRadius: AppRadius.small)
                        .fill(AppColor.accentSoft)
                )
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: exercise.title))
    }

    private func board(size: CGSize) -> some View {
        let fretWidth = size.width / CGFloat(frets.count)
        let stringY = { (string: Int) in Self.boardInset + Self.dotSize / 2 + CGFloat(string - 1) * Self.stringSpacing }
        let noteX = { (fret: Int) in (CGFloat(fret - frets.lowerBound) + 0.5) * fretWidth }

        return ZStack(alignment: .topLeading) {
            ForEach(1...6, id: \.self) { string in
                Path { path in
                    path.move(to: CGPoint(x: 0, y: stringY(string)))
                    path.addLine(to: CGPoint(x: size.width, y: stringY(string)))
                }
                .stroke(AppColor.accentText.opacity(0.35), lineWidth: 0.75 + CGFloat(string) * 0.2)
            }

            Path { path in
                for index in 1..<max(frets.count, 1) {
                    let x = CGFloat(index) * fretWidth
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: size.height))
                }
            }
            .stroke(AppColor.accentText.opacity(0.15), lineWidth: 1)

            ForEach(Array(dots.enumerated()), id: \.offset) { _, dot in
                dotView(dot)
                    .position(x: noteX(dot.note.fret), y: stringY(dot.note.string))
            }
        }
    }

    private enum DotStyle {
        case active
        case opening
        case faint
    }

    private struct Dot {
        let note: FingerNote
        let style: DotStyle
    }

    private var dots: [Dot] {
        guard let activeNoteIndex, exercise.notes.indices.contains(activeNoteIndex) else {
            var seen = Set<[Int]>()
            return exercise.notes.enumerated()
                .filter { seen.insert([$0.element.string, $0.element.fret]).inserted }
                .map { Dot(note: $0.element, style: $0.offset < 4 ? .opening : .faint) }
        }
        let next = exercise.notes[(activeNoteIndex + 1) % exercise.notes.count]
        let active = exercise.notes[activeNoteIndex]
        let isSameSpot = next.string == active.string && next.fret == active.fret
        return (isSameSpot ? [] : [Dot(note: next, style: .faint)]) + [Dot(note: active, style: .active)]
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
        case .opening:
            label
                .foregroundColor(AppColor.textOnAccent)
                .background(Circle().fill(AppColor.accent))
        case .faint:
            label
                .foregroundColor(AppColor.accentText)
                .background(Circle().fill(AppColor.surface))
        }
    }
}

/// The exercise's opening hand position for list cards: three strings around it, finger numbers in the dots.
struct FingerFretboardThumbnail: View {
    let exercise: FingerExercise

    private static let stringCount = 3
    private static let dotRadius: CGFloat = 10

    var body: some View {
        Canvas { context, size in
            let notes = exercise.notes.prefix(4)
            let firstFret = notes.map { $0.fret - $0.finger + 1 }.min() ?? 1
            let fretCount = max(4, (notes.map(\.fret).max() ?? firstFret) - firstFret + 1)
            let firstString = min(max((notes.map(\.string).min() ?? 1) - 1, 1), 6 - Self.stringCount + 1)
            let fretWidth = size.width / CGFloat(fretCount)
            let stringGap = size.height / CGFloat(Self.stringCount)
            let stringY = { (string: Int) in (CGFloat(string - firstString) + 0.5) * stringGap }

            for string in firstString..<(firstString + Self.stringCount) {
                var line = Path()
                line.move(to: CGPoint(x: 0, y: stringY(string)))
                line.addLine(to: CGPoint(x: size.width, y: stringY(string)))
                context.stroke(line, with: .color(AppColor.accentText.opacity(0.35)), lineWidth: 0.75 + CGFloat(string) * 0.2)
            }

            var frets = Path()
            for index in 1..<fretCount {
                let x = CGFloat(index) * fretWidth
                frets.move(to: CGPoint(x: x, y: 0))
                frets.addLine(to: CGPoint(x: x, y: size.height))
            }
            context.stroke(frets, with: .color(AppColor.accentText.opacity(0.15)), lineWidth: 1)

            for note in Set(notes) {
                let center = CGPoint(x: (CGFloat(note.fret - firstFret) + 0.5) * fretWidth, y: stringY(note.string))
                let radius = Self.dotRadius
                let dot = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
                context.fill(Path(ellipseIn: dot), with: .color(AppColor.accent))
                context.draw(
                    Text(verbatim: "\(note.finger)")
                        .font(.akorioFixed(12, .bold))
                        .foregroundColor(AppColor.textOnAccent),
                    at: center
                )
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
