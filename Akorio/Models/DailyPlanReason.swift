//
//  DailyPlanReason.swift
//  Akorio
//

import Foundation

/// Why the plan picked an exercise. `sessions` is newest first.
enum DailyPlanReason: Equatable {
    case newExercise
    case tempoChange(from: Int, to: Int)
    case untilLearned
    case review
    case allNewChords
    case newChords([String])
    case practiceChords([String])
    case newRhythm
    case targetTempo(Int)
    case atTargetTempo

    static func finger(
        _ exercise: FingerExercise,
        sessions: [PracticeSession],
        calendar: Calendar = .autoupdatingCurrent
    ) -> DailyPlanReason {
        guard let last = sessions.first(where: { $0.fingerExerciseID == exercise.id }) else { return .newExercise }
        if FingerExerciseCatalog.isLearned(exercise, in: sessions, calendar: calendar) { return .review }
        let bpm = exercise.startingBPM(from: sessions)
        return bpm == last.bpm ? .untilLearned : .tempoChange(from: last.bpm, to: bpm)
    }

    static func chords(
        _ labels: [String],
        sessions: [PracticeSession],
        calendar: Calendar = .autoupdatingCurrent
    ) -> DailyPlanReason {
        let new = labels.filter { ChordPlanner.isNew($0, in: sessions, calendar: calendar) }
        // The row already lists the chords, so they are named only when they differ from it.
        guard new.isEmpty else { return new == labels ? .allNewChords : .newChords(new) }
        let unlearned = labels.filter { !ChordPlanner.isLearned($0, in: sessions, calendar: calendar) }
        if unlearned.isEmpty { return .review }
        return unlearned == labels ? .untilLearned : .practiceChords(unlearned)
    }

    static func rhythm(_ plan: RhythmSessionPlan, records: [RhythmPracticeRecord]) -> DailyPlanReason {
        guard plan.isCurrentStop else { return .review }
        guard records.contains(where: { $0.patternID == plan.focus.id }) else { return .newRhythm }
        return plan.startsAtTarget ? .atTargetTempo : .targetTempo(plan.focus.suggestedBPM)
    }

    var text: String {
        switch self {
        case .newExercise: String(localized: "Yeni egzersiz")
        case .tempoChange(let from, let to): String(localized: "Tempo \(from) → \(to) BPM")
        case .untilLearned: String(localized: "Öğrenene kadar devam")
        case .review: String(localized: "Unutmamak için tekrar")
        case .allNewChords: String(localized: "Yeni akorlar")
        case .newChords(let labels): String(localized: "Yeni: \(labels.joined(separator: ", "))")
        case .practiceChords(let labels): String(localized: "Pekiştirme: \(labels.joined(separator: ", "))")
        case .newRhythm: String(localized: "Yeni ritim")
        case .targetTempo(let bpm): String(localized: "Hedef: \(bpm) BPM")
        case .atTargetTempo: String(localized: "Hedef tempodasın")
        }
    }
}
