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
}
