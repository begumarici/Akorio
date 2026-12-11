//
//  RhythmPattern.swift
//  Akorio
//

import Foundation

enum RhythmStroke: Hashable, Sendable {
    case down
    case up
    case mutedDown
    case rest

    var isStrum: Bool { self != .rest }

    init?(symbol: Character) {
        switch symbol {
        case "D": self = .down
        case "U": self = .up
        case "X": self = .mutedDown
        case "-": self = .rest
        default: return nil
        }
    }
}

struct RhythmStep: Hashable, Sendable {
    let stroke: RhythmStroke
    let isAccented: Bool
}

enum RhythmMeter: String, CaseIterable, Hashable, Sendable {
    case fourFour
    case threeFour
    case sixEight

    var label: String {
        switch self {
        case .fourFour: "4/4"
        case .threeFour: "3/4"
        case .sixEight: "6/8"
        }
    }

    /// The pulses a listener counts in one bar; 6/8 is counted in six for beginners.
    var beatCount: Int {
        switch self {
        case .fourFour: 4
        case .threeFour: 3
        case .sixEight: 6
        }
    }

    var accentedBeats: Set<Int> {
        self == .sixEight ? [0, 3] : [0]
    }
}

enum RhythmSubdivision: Hashable, Sendable {
    case quarter
    case eighth
    case sixteenth

    func stepsPerBeat(for meter: RhythmMeter) -> Int {
        switch (meter, self) {
        case (.sixEight, .sixteenth): 2
        case (.sixEight, _): 1
        case (_, .quarter): 1
        case (_, .eighth): 2
        case (_, .sixteenth): 4
        }
    }

    func stepInterval(atBPM bpm: Int, for meter: RhythmMeter) -> TimeInterval {
        60.0 / Double(max(1, bpm)) / Double(stepsPerBeat(for: meter))
    }

    func countLabels(for meter: RhythmMeter) -> [String] {
        let suffixes: [String] = switch stepsPerBeat(for: meter) {
        case 1: [""]
        case 2: ["", "&"]
        default: ["", "e", "&", "a"]
        }
        return (1...meter.beatCount).flatMap { beat in
            suffixes.map { $0.isEmpty ? "\(beat)" : $0 }
        }
    }
}

enum RhythmLevel: Int, CaseIterable, Comparable, Hashable, Sendable {
    case beginner
    case intermediate
    case advanced

    var title: String {
        switch self {
        case .beginner: String(localized: "Başlangıç")
        case .intermediate: String(localized: "Orta")
        case .advanced: String(localized: "İleri")
        }
    }

    static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

enum RhythmStyle: String, CaseIterable, Hashable, Sendable {
    case basic
    case pop
    case acoustic
    case rock
    case ballad
    case waltz
    case reggae
    case funk

    var title: String {
        switch self {
        case .basic: String(localized: "Temel")
        case .pop: String(localized: "Pop")
        case .acoustic: String(localized: "Akustik")
        case .rock: String(localized: "Rock")
        case .ballad: String(localized: "Balad")
        case .waltz: String(localized: "Vals")
        case .reggae: String(localized: "Reggae")
        case .funk: String(localized: "Funk")
        }
    }
}

struct RhythmPattern: Identifiable, Hashable, Sendable {
    /// Stable across releases; favourites and progress are stored against it.
    let id: String
    let style: RhythmStyle
    let number: Int
    let level: RhythmLevel
    let meter: RhythmMeter
    let subdivision: RhythmSubdivision
    let suggestedBPM: Int
    let steps: [RhythmStep]

    init(
        _ id: String,
        _ style: RhythmStyle,
        _ number: Int,
        _ level: RhythmLevel,
        _ meter: RhythmMeter,
        _ subdivision: RhythmSubdivision,
        bpm: Int,
        _ notation: String
    ) {
        self.id = id
        self.style = style
        self.number = number
        self.level = level
        self.meter = meter
        self.subdivision = subdivision
        suggestedBPM = bpm

        let stepsPerBeat = subdivision.stepsPerBeat(for: meter)
        steps = notation.compactMap { RhythmStroke(symbol: $0) }.enumerated().map { index, stroke in
            let isOnBeat = index % stepsPerBeat == 0
            let accented = isOnBeat && meter.accentedBeats.contains(index / stepsPerBeat)
            return RhythmStep(stroke: stroke, isAccented: accented && stroke.isStrum)
        }
    }

    var title: String {
        String(localized: "\(style.title) Ritim – \(number)")
    }

    /// "Başlangıç · 4/4"
    var levelAndMeter: String {
        "\(level.title) · \(meter.label)"
    }

    var countLabels: [String] {
        subdivision.countLabels(for: meter)
    }

    func stepInterval(atBPM bpm: Int) -> TimeInterval {
        subdivision.stepInterval(atBPM: bpm, for: meter)
    }
}
