//
//  FingerExercise.swift
//  Akorio
//

import Foundation

enum FingerTechnique: Hashable, Sendable {
    case pick
    case hammerOn
    case pullOff

    /// Tab marks over a note sounded by the fretting hand alone.
    var symbol: String? {
        switch self {
        case .pick: nil
        case .hammerOn: "h"
        case .pullOff: "p"
        }
    }
}

struct FingerNote: Hashable, Sendable {
    /// Numbered as in tab: 1 is the high E string, 6 the low E.
    let string: Int
    let fret: Int
    let finger: Int
    let technique: FingerTechnique
}

struct FingerExercise: Identifiable, Hashable, Sendable {
    /// Stable across releases; favourites and history are stored against it.
    let id: String
    let title: String
    let hint: String
    let level: RhythmLevel
    let suggestedBPM: Int
    let notes: [FingerNote]

    /// Enough passes for about 64 notes, so every session takes a similar time.
    var repetitions: Int {
        max(1, Int((Double(Self.notesPerSession) / Double(max(notes.count, 1))).rounded(.up)))
    }

    /// One note per beat.
    func duration(atBPM bpm: Int) -> TimeInterval {
        Double(notes.count * repetitions) * 60 / Double(max(bpm, 1))
    }

    private static let notesPerSession = 64

    static let bpmRange = 30...200

    /// Picks up at the tempo of the latest saved session, else the suggested one.
    /// `sessions` is newest first.
    func startingBPM(from sessions: [PracticeSession]) -> Int {
        let last = sessions.first { $0.fingerExerciseID == id }?.bpm ?? suggestedBPM
        return min(max(last, Self.bpmRange.lowerBound), Self.bpmRange.upperBound)
    }
}

struct FingerSessionPlan: Hashable {
    let exercise: FingerExercise
    let startBPM: Int
}
