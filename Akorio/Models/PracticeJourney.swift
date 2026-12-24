//
//  PracticeJourney.swift
//  Akorio
//

import Foundation

enum PracticeJourney {
    /// Which day of playing today is, counting the first practice as day 1; nil before any practice.
    static func dayNumber(
        of sessions: [PracticeSession],
        now: Date = Date(),
        calendar: Calendar = .autoupdatingCurrent
    ) -> Int? {
        guard let first = sessions.map(\.completedAt).min() else { return nil }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: first), to: calendar.startOfDay(for: now)).day ?? 0
        return max(0, days) + 1
    }

    /// The seven days of the current calendar week and whether each had practice.
    static func week(
        of sessions: [PracticeSession],
        now: Date = Date(),
        calendar: Calendar = .autoupdatingCurrent
    ) -> [(day: Date, practiced: Bool)] {
        guard let start = calendar.dateInterval(of: .weekOfYear, for: now)?.start else { return [] }
        let practiced = Set(sessions.map { calendar.startOfDay(for: $0.completedAt) })
        return (0..<7).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: start).map { (day: $0, practiced: practiced.contains($0)) }
        }
    }
}
