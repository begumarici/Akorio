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

    /// How far above the suggested tempo the ladder may climb.
    static let tempoHeadroom = 20

    var maxBPM: Int { suggestedBPM + Self.tempoHeadroom }

    /// The tempo after a session: a comfortable one steps up, a hard one steps down.
    /// Two "okay" sessions in a row at the same tempo also step up, so it never stalls.
    /// `previous` is the exercise's session before the one just rated.
    func nextBPM(_ bpm: Int, after rating: RhythmRating?, previous: PracticeSession? = nil) -> Int {
        var change = rating?.bpmChange ?? 0
        if rating == .okay, previous?.fingerRating == .okay, previous?.bpm == bpm {
            change = RhythmRating.easy.bpmChange
        }
        // A tempo the user set above the ceiling stays where it is rather than being pulled down.
        return min(max(bpm + change, Self.bpmRange.lowerBound), max(maxBPM, bpm))
    }

    /// Picks up from the latest saved session's tempo and rating, else starts at the suggested tempo.
    /// `sessions` is newest first.
    func startingBPM(from sessions: [PracticeSession]) -> Int {
        let own = sessions.filter { $0.fingerExerciseID == id }
        guard let last = own.first else {
            return suggestedBPM
        }
        return nextBPM(last.bpm, after: last.fingerRating, previous: own.dropFirst().first)
    }
}

struct FingerSessionPlan: Hashable {
    let exercise: FingerExercise
    let startBPM: Int
}
