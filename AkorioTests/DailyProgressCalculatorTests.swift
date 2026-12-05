import Foundation
import Testing
@testable import Akorio

@MainActor
struct DailyProgressCalculatorTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    @Test("No sessions gives zero progress and an empty week")
    func noSessions() {
        let progress = calculate(sessions: [], goal: 10, now: date(2026, 12, 4))

        #expect(progress.todaySeconds == 0)
        #expect(progress.fraction == 0)
        #expect(!progress.isGoalMet)
        #expect(progress.week.count == 7)
        #expect(progress.week.allSatisfy { $0.seconds == 0 })
    }

    @Test("Only today's sessions count toward today's progress")
    func todayOnly() {
        let sessions = [
            session(on: date(2026, 12, 4, hour: 9), duration: 120),
            session(on: date(2026, 12, 4, hour: 20), duration: 180),
            session(on: date(2026, 12, 3, hour: 23), duration: 600),
        ]

        let progress = calculate(sessions: sessions, goal: 10, now: date(2026, 12, 4, hour: 21))

        #expect(progress.todaySeconds == 300)
        #expect(progress.fraction == 0.5)
        #expect(!progress.isGoalMet)
    }

    @Test("Progress is capped at the goal once it is met")
    func goalMet() {
        let sessions = [session(on: date(2026, 12, 4), duration: 900)]

        let progress = calculate(sessions: sessions, goal: 10, now: date(2026, 12, 4))

        #expect(progress.isGoalMet)
        #expect(progress.fraction == 1)
    }

    @Test("The week runs oldest first and ends with today")
    func weekOrder() {
        let sessions = [
            session(on: date(2026, 12, 4), duration: 60),
            session(on: date(2026, 11, 28), duration: 240),
            session(on: date(2026, 11, 27), duration: 999),
        ]

        let progress = calculate(sessions: sessions, goal: 10, now: date(2026, 12, 4))

        #expect(progress.week.first?.day == calendar.startOfDay(for: date(2026, 11, 28)))
        #expect(progress.week.last?.day == calendar.startOfDay(for: date(2026, 12, 4)))
        #expect(progress.week.map(\.seconds) == [240, 0, 0, 0, 0, 0, 60])
    }

    private func calculate(sessions: [PracticeSession], goal: Int, now: Date) -> DailyProgress {
        DailyProgressCalculator.calculate(
            from: sessions,
            goalMinutes: goal,
            now: now,
            calendar: calendar
        )
    }

    private func session(on completedAt: Date, duration: Int = 60) -> PracticeSession {
        PracticeSession(
            completedAt: completedAt,
            durationSeconds: duration,
            chordTransitionCount: 1,
            bpm: 80,
            beatsPerChord: 4,
            chordLabels: ["C"]
        )
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }
}
