//
//  ChordPlanner.swift
//  Akorio
//

import Foundation

/// Picks the chords of the daily plan from what was really practiced, never from what
/// was merely opened. Teachers start with a pair of chords and add one only once the
/// pair is comfortable, so the plan grows the same way.
enum ChordPlanner {
    /// Shorter sessions are someone opening and closing the screen, not practice.
    static let minimumSessionSeconds = 60
    /// Same rule as the finger exercises: repeated on separate days.
    static let learnedMinimumSessions = 3
    static let learnedMinimumDays = 2

    /// How many unlearned chords are worked on at once.
    static let workingCount = 2
    /// Learned chords brought back so they aren't forgotten.
    static let reviewCount = 2

    /// Easiest first; each step adds chords to the previous one.
    static let path = ChordLevel.intermediate.chordLabels

    /// The chords being learned now, plus the learned ones practiced longest ago.
    /// Once every chord on the path is learned, the four practiced longest ago.
    static func dailyChords(
        after sessions: [PracticeSession],
        calendar: Calendar = .autoupdatingCurrent
    ) -> [String] {
        let history = history(of: sessions, calendar: calendar)
        let learned = path.filter { isLearned($0, in: history) }
        let working = path.filter { !learned.contains($0) }.prefix(workingCount)

        guard !working.isEmpty else {
            return Array(oldestFirst(path, in: history).prefix(workingCount + reviewCount))
        }
        return Array(working) + oldestFirst(learned, in: history).prefix(reviewCount)
    }

    /// A chord that has never been part of real practice.
    static func isNew(_ label: String, in sessions: [PracticeSession], calendar: Calendar = .autoupdatingCurrent) -> Bool {
        history(of: sessions, calendar: calendar)[label] == nil
    }

    static func isLearned(_ label: String, in sessions: [PracticeSession], calendar: Calendar = .autoupdatingCurrent) -> Bool {
        isLearned(label, in: history(of: sessions, calendar: calendar))
    }

    // MARK: - History
    private struct ChordHistory {
        var sessionCount = 0
        var days: Set<Date> = []
        var lastPracticed = Date.distantPast
    }

    private static func history(of sessions: [PracticeSession], calendar: Calendar) -> [String: ChordHistory] {
        var result: [String: ChordHistory] = [:]
        for session in sessions where session.kind == .chord && session.durationSeconds >= minimumSessionSeconds {
            for label in Set(session.chordLabels) {
                var entry = result[label, default: ChordHistory()]
                entry.sessionCount += 1
                entry.days.insert(calendar.startOfDay(for: session.completedAt))
                entry.lastPracticed = max(entry.lastPracticed, session.completedAt)
                result[label] = entry
            }
        }
        return result
    }

    private static func isLearned(_ label: String, in history: [String: ChordHistory]) -> Bool {
        guard let entry = history[label] else { return false }
        return entry.sessionCount >= learnedMinimumSessions && entry.days.count >= learnedMinimumDays
    }

    private static func oldestFirst(_ labels: [String], in history: [String: ChordHistory]) -> [String] {
        // Equal dates keep the order of `labels`, so the result never depends on the sort's stability.
        labels.enumerated()
            .sorted { lhs, rhs in
                let left = history[lhs.element]?.lastPracticed ?? .distantPast
                let right = history[rhs.element]?.lastPracticed ?? .distantPast
                return left == right ? lhs.offset < rhs.offset : left < right
            }
            .map(\.element)
    }
}
