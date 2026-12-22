//
//  RhythmSession.swift
//  Akorio
//

import Foundation

/// The three focus rounds add one difficulty at a time: right hand only, then a chord, then chord changes.
enum RhythmFocusRound: Int, CaseIterable, Hashable {
    case muted
    case oneChord
    case chordChange

    var title: String {
        switch self {
        case .muted: String(localized: "Susturulmuş teller")
        case .oneChord: String(localized: "Tek akor")
        case .chordChange: String(localized: "Akor değişimi")
        }
    }

    var instruction: String {
        switch self {
        case .muted: String(localized: "Telleri sol elinle sustur, sadece sağ elin ritmine odaklan. Sayıları sesli say.")
        case .oneChord: String(localized: "Ekrandaki akoru bas ve ritmi çal. Çalmadığın yerlerde de elini aşağı yukarı sallamaya devam et, sadece tellere dokunma.")
        case .chordChange: String(localized: "Her ölçünün başında ritmi bozmadan sıradaki akora geç.")
        }
    }
}

enum RhythmSessionStepKind: Hashable {
    case warmUp
    case focus(RhythmFocusRound)
    case review

    var title: String {
        switch self {
        case .warmUp: String(localized: "Isınma")
        case .focus(let round): round.title
        case .review: String(localized: "Tekrar")
        }
    }

    var instruction: String {
        switch self {
        case .warmUp: String(localized: "Telleri sol elinle sustur ve elini ritimle birlikte salla.")
        case .focus(let round): round.instruction
        case .review: String(localized: "Daha önce çalıştığın bu ritmi akorları değiştirerek çal, unutmaman için.")
        }
    }

    var icon: String {
        switch self {
        case .warmUp: "figure.cooldown"
        case .focus(.muted): "hand.raised.fill"
        case .focus(.oneChord): "guitars.fill"
        case .focus(.chordChange): "arrow.left.arrow.right"
        case .review: "arrow.counterclockwise"
        }
    }
}

struct RhythmChordGroup: Hashable {
    let title: String
    let labels: [String]
    /// Easy open chords keep the attention on the strumming hand.
    let isRecommended: Bool
}

struct RhythmSessionChords: Hashable {
    var single: String
    var change: [String]

    static let groups: [RhythmChordGroup] = {
        let easy = ChordLevel.intermediate.chordLabels
        let hard = ChordLevel.advanced.chordLabels.filter { !easy.contains($0) }
        let expert = ChordLevel.expert.chordLabels.filter { !easy.contains($0) && !hard.contains($0) }
        return [
            RhythmChordGroup(
                title: "\(ChordLevel.beginner.tabTitle) & \(ChordLevel.intermediate.tabTitle)",
                labels: easy,
                isRecommended: true
            ),
            RhythmChordGroup(title: ChordLevel.advanced.tabTitle, labels: hard, isRecommended: false),
            RhythmChordGroup(title: ChordLevel.expert.tabTitle, labels: expert, isRecommended: false),
        ]
    }()

    static let choices = groups.flatMap(\.labels)

    /// Beginners switch between neighbouring shapes; later levels use a wider move.
    static func defaults(for level: RhythmLevel) -> Self {
        switch level {
        case .beginner: RhythmSessionChords(single: "Em", change: ["Em", "Am"])
        case .intermediate: RhythmSessionChords(single: "G", change: ["G", "C"])
        case .advanced: RhythmSessionChords(single: "Am", change: ["C", "G"])
        }
    }

    var stored: [String] { [single] + change }
}

extension RhythmSessionChords {
    /// Stored as `[single, change1, change2]`.
    init?(stored: [String]) {
        guard stored.count == 3 else { return nil }
        self.init(single: stored[0], change: Array(stored[1...]))
    }
}

struct RhythmSessionStep: Hashable {
    let kind: RhythmSessionStepKind
    let pattern: RhythmPattern
    /// Fixed for warm-up and review; focus rounds follow the session's tempo ladder instead.
    let bpm: Int
    let durationSeconds: Int
    /// Played in turn, one per bar; empty when the strings are muted.
    var chords: [String] = []

    var isFocus: Bool {
        if case .focus = kind { return true }
        return false
    }
}

enum RhythmRating: String, CaseIterable, Hashable {
    case hard
    case okay
    case easy

    var title: String {
        switch self {
        case .hard: String(localized: "Zorlandım")
        case .okay: String(localized: "İdare eder")
        case .easy: String(localized: "Rahattı")
        }
    }

    var icon: String {
        switch self {
        case .hard: "tortoise.fill"
        case .okay: "equal"
        case .easy: "hare.fill"
        }
    }

    var bpmChange: Int {
        switch self {
        case .hard: -RhythmSessionPlanner.tempoStep
        case .okay: 0
        case .easy: RhythmSessionPlanner.tempoStep
        }
    }
}

/// Callers pass these newest first.
struct RhythmPracticeRecord: Equatable {
    let patternID: String
    let bpm: Int
    let completedAt: Date
    /// A focus round was played at the suggested tempo and not rated hard.
    var targetReached = false
}

struct RhythmSessionPlan: Hashable {
    let focus: RhythmPattern
    let startBPM: Int
    let chords: RhythmSessionChords
    let steps: [RhythmSessionStep]
    /// The focus is the path's current stop, so confirming its target tempo moves the path on.
    let isCurrentStop: Bool
    let nextStop: RhythmPattern?

    /// How far the starting tempo has climbed from a new pattern's first tempo to its suggested one.
    var targetProgress: Double {
        let floor = focus.suggestedBPM - RhythmSessionPlanner.firstTimeSlowdown
        return min(max(Double(startBPM - floor) / Double(RhythmSessionPlanner.firstTimeSlowdown), 0), 1)
    }

    var startsAtTarget: Bool { startBPM >= focus.suggestedBPM }

    var totalSeconds: Int { steps.reduce(0) { $0 + $1.durationSeconds } }
    var totalMinutes: Int { Int((Double(totalSeconds) / 60).rounded()) }
    var focusRoundCount: Int { steps.filter(\.isFocus).count }
}

struct RhythmPathStop: Identifiable, Equatable {
    enum State { case passed, current, upcoming }

    let pattern: RhythmPattern
    let state: State

    var id: String { pattern.id }
}

enum RhythmSessionPlanner {
    static let tempoStep = 5
    static let bpmRange = 40...200
    static let warmUpSeconds = 60
    static let focusRoundSeconds = 90
    static let reviewSeconds = 60
    /// A new pattern starts this far below its suggested tempo.
    static let firstTimeSlowdown = 15

    /// Focus: the current stop on the path, else (path finished) the longest-unpractised pattern.
    static func plan(
        records: [RhythmPracticeRecord],
        chords: RhythmSessionChords? = nil,
        catalog: [RhythmPattern] = RhythmCatalog.patterns
    ) -> RhythmSessionPlan {
        plan(focus: focus(records: records, catalog: catalog), records: records, chords: chords, catalog: catalog)
    }

    /// Patterns in catalog order; only the current stop can be passed, so practice elsewhere never skips ahead.
    static func path(
        records: [RhythmPracticeRecord],
        catalog: [RhythmPattern] = RhythmCatalog.patterns
    ) -> [RhythmPathStop] {
        let passedCount = passedStopCount(records: records, catalog: catalog)
        let current = focus(records: records, catalog: catalog)
        return catalog.enumerated().map { index, pattern in
            let state: RhythmPathStop.State = if pattern.id == current.id {
                .current
            } else if index < passedCount {
                .passed
            } else {
                .upcoming
            }
            return RhythmPathStop(pattern: pattern, state: state)
        }
    }

    static func plan(
        focus: RhythmPattern,
        records: [RhythmPracticeRecord],
        chords: RhythmSessionChords? = nil,
        catalog: [RhythmPattern] = RhythmCatalog.patterns
    ) -> RhythmSessionPlan {
        plan(focus: focus, records: records, chords: chords, lastBPM: lastBPMByPattern(records), catalog: catalog)
    }

    /// How far above a pattern's suggested tempo the ladder may climb.
    static let tempoHeadroom = 20

    /// A tempo already above the ceiling stays where it is rather than being pulled down.
    /// Two "okay" ratings in a row also step up, as in finger exercises.
    static func nextBPM(
        _ bpm: Int,
        after rating: RhythmRating,
        previous: RhythmRating? = nil,
        for pattern: RhythmPattern
    ) -> Int {
        let change = rating == .okay && previous == .okay ? tempoStep : rating.bpmChange
        return min(clamp(bpm + change), max(pattern.suggestedBPM + tempoHeadroom, bpm))
    }

    private static func plan(
        focus: RhythmPattern,
        records: [RhythmPracticeRecord],
        chords: RhythmSessionChords?,
        lastBPM: [String: Int],
        catalog: [RhythmPattern]
    ) -> RhythmSessionPlan {
        let chords = chords ?? .defaults(for: focus.level)
        let startBPM = clamp(lastBPM[focus.id] ?? focus.suggestedBPM - firstTimeSlowdown)
        var steps: [RhythmSessionStep] = []

        // Steady eighths warm up the down-up arm motion; beginners use plain downstrokes.
        let warmUpID = focus.level == .beginner ? "basic-1" : "basic-2"
        if warmUpID != focus.id, let warmUp = catalog.first(where: { $0.id == warmUpID }) {
            steps.append(RhythmSessionStep(kind: .warmUp, pattern: warmUp, bpm: 60, durationSeconds: warmUpSeconds))
        }

        for round in RhythmFocusRound.allCases {
            let roundChords: [String] = switch round {
            case .muted: []
            case .oneChord: [chords.single]
            case .chordChange: chords.change
            }
            steps.append(RhythmSessionStep(
                kind: .focus(round), pattern: focus, bpm: startBPM,
                durationSeconds: focusRoundSeconds, chords: roundChords
            ))
        }

        let reviewRecord = records.first { $0.patternID != focus.id && $0.patternID != warmUpID }
        if let reviewRecord, let review = catalog.first(where: { $0.id == reviewRecord.patternID }) {
            steps.append(RhythmSessionStep(
                kind: .review, pattern: review, bpm: clamp(reviewRecord.bpm),
                durationSeconds: reviewSeconds, chords: chords.change
            ))
        }

        let passedCount = passedStopCount(records: records, catalog: catalog)
        let isCurrentStop = passedCount < catalog.count && catalog[passedCount].id == focus.id
        return RhythmSessionPlan(
            focus: focus,
            startBPM: startBPM,
            chords: chords,
            steps: steps,
            isCurrentStop: isCurrentStop,
            nextStop: isCurrentStop && passedCount + 1 < catalog.count ? catalog[passedCount + 1] : nil
        )
    }

    private static func focus(records: [RhythmPracticeRecord], catalog: [RhythmPattern]) -> RhythmPattern {
        let passedCount = passedStopCount(records: records, catalog: catalog)
        return passedCount < catalog.count ? catalog[passedCount] : leastRecentlyPractised(catalog, records: records)
    }

    /// Replays history in order: a session moves the path on only if it was on the current stop and confirmed its target tempo.
    private static func passedStopCount(records: [RhythmPracticeRecord], catalog: [RhythmPattern]) -> Int {
        var count = 0
        for record in records.sorted(by: { $0.completedAt < $1.completedAt }) where count < catalog.count {
            if record.targetReached, record.patternID == catalog[count].id {
                count += 1
            }
        }
        return count
    }

    private static func lastBPMByPattern(_ records: [RhythmPracticeRecord]) -> [String: Int] {
        records.reduce(into: [String: Int]()) { result, record in
            if result[record.patternID] == nil { result[record.patternID] = record.bpm }
        }
    }

    private static func leastRecentlyPractised(_ catalog: [RhythmPattern], records: [RhythmPracticeRecord]) -> RhythmPattern {
        let lastPlayed = records.reduce(into: [String: Date]()) { result, record in
            if result[record.patternID] == nil { result[record.patternID] = record.completedAt }
        }
        return catalog.min { (lastPlayed[$0.id] ?? .distantPast) < (lastPlayed[$1.id] ?? .distantPast) } ?? catalog[0]
    }

    private static func clamp(_ bpm: Int) -> Int {
        min(max(bpm, bpmRange.lowerBound), bpmRange.upperBound)
    }
}
