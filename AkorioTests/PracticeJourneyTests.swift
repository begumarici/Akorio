//
//  PracticeJourneyTests.swift
//  AkorioTests
//

import Foundation
import Testing
@testable import Akorio

struct PracticeJourneyTests {
    private func session(on date: Date) -> PracticeSession {
        PracticeSession(completedAt: date, durationSeconds: 60, chordTransitionCount: 0, bpm: 60, beatsPerChord: 4, chordLabels: ["Am"])
    }

    @Test("The first practice is day one, and days count on even without practice")
    func dayNumber() throws {
        let calendar = Calendar(identifier: .gregorian)
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 22, hour: 9)))
        let threeDaysAgo = try #require(calendar.date(byAdding: .day, value: -3, to: now))

        #expect(PracticeJourney.dayNumber(of: [], now: now, calendar: calendar) == nil)
        #expect(PracticeJourney.dayNumber(of: [session(on: now)], now: now, calendar: calendar) == 1)
        #expect(PracticeJourney.dayNumber(of: [session(on: now), session(on: threeDaysAgo)], now: now, calendar: calendar) == 4)
    }

    @Test("The week starts on the calendar's first day and marks practised days")
    func week() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 2
        // A Tuesday, so the week starts the day before.
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 22, hour: 9)))

        let week = PracticeJourney.week(of: [session(on: now)], now: now, calendar: calendar)

        #expect(week.count == 7)
        #expect(week.map(\.practiced) == [false, true, false, false, false, false, false])
    }
}
