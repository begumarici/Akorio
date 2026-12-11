//
//  RhythmCatalog.swift
//  Akorio
//

import Foundation

/// Built-in rhythms in teaching order: downstrokes, eighths, missed strums,
/// 3/4 and 6/8, then sixteenths and syncopation. "Recommended" sorting uses this order.
/// Notation: D down, U up, X muted down, - hand moves without touching the strings.
enum RhythmCatalog {
    static let patterns: [RhythmPattern] = [
        RhythmPattern("basic-1", .basic, 1, .beginner, .fourFour, .quarter, bpm: 70, "DDDD"),
        RhythmPattern("basic-2", .basic, 2, .beginner, .fourFour, .eighth, bpm: 70, "DUDUDUDU"),
        RhythmPattern("basic-3", .basic, 3, .beginner, .fourFour, .eighth, bpm: 80, "D-DUD-DU"),
        RhythmPattern("ballad-1", .ballad, 1, .beginner, .fourFour, .eighth, bpm: 70, "D---DUDU"),
        RhythmPattern("waltz-1", .waltz, 1, .beginner, .threeFour, .quarter, bpm: 90, "DDD"),
        RhythmPattern("acoustic-1", .acoustic, 1, .beginner, .sixEight, .eighth, bpm: 70, "D--D--"),

        RhythmPattern("pop-1", .pop, 1, .intermediate, .fourFour, .eighth, bpm: 90, "D-DU-UDU"),
        RhythmPattern("pop-2", .pop, 2, .intermediate, .fourFour, .eighth, bpm: 95, "DUDU-UDU"),
        RhythmPattern("ballad-2", .ballad, 2, .intermediate, .fourFour, .eighth, bpm: 75, "D--UDUDU"),
        RhythmPattern("waltz-2", .waltz, 2, .intermediate, .threeFour, .eighth, bpm: 90, "D-DUDU"),
        RhythmPattern("acoustic-2", .acoustic, 2, .intermediate, .sixEight, .eighth, bpm: 70, "DDUDDU"),
        RhythmPattern("rock-1", .rock, 1, .intermediate, .fourFour, .eighth, bpm: 100, "DDDDDDDD"),
        RhythmPattern("reggae-1", .reggae, 1, .intermediate, .fourFour, .eighth, bpm: 80, "-U-U-U-U"),

        RhythmPattern("pop-3", .pop, 3, .advanced, .fourFour, .eighth, bpm: 95, "D-XU-UXU"),
        RhythmPattern("waltz-3", .waltz, 3, .advanced, .threeFour, .sixteenth, bpm: 75, "D--UD-DUD-DU"),
        RhythmPattern("acoustic-3", .acoustic, 3, .advanced, .sixEight, .sixteenth, bpm: 65, "D-DUDUD-DUDU"),
        RhythmPattern("funk-1", .funk, 1, .advanced, .fourFour, .sixteenth, bpm: 85, "D-DU-UD-D-DU-UDU"),
        RhythmPattern("funk-2", .funk, 2, .advanced, .fourFour, .sixteenth, bpm: 85, "D--U-UD-D--U-UDU"),
    ]

    static func pattern(id: String) -> RhythmPattern? {
        patterns.first { $0.id == id }
    }

    /// Steps through the catalog, wrapping around at either end.
    static func pattern(offsetBy offset: Int, from pattern: RhythmPattern) -> RhythmPattern {
        guard let index = patterns.firstIndex(of: pattern) else { return pattern }
        let count = patterns.count
        return patterns[((index + offset) % count + count) % count]
    }
}
