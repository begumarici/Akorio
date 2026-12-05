import Foundation
import Testing
@testable import Akorio

@MainActor
struct MonthProgressCalculatorTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        calendar.firstWeekday = 2
        return calendar
    }

    @Test("The grid starts on the calendar's first weekday and fills whole weeks")
    func gridPadding() {
        // December 2026 starts on a Tuesday; with Monday first, one blank leads.
        let progress = calculate(sessions: [], now: date(2026, 12, 5))

        #expect(progress.cells.first! == nil)
        #expect(progress.cells[1]?.date == date(2026, 12, 1, hour: 0))
        #expect(progress.cells.count % 7 == 0)
        #expect(progress.cells.compactMap { $0 }.count == 31)
    }

    @Test("Days are marked practiced or goal met against the goal")
    func dayStates() {
        let sessions = [
            session(on: date(2026, 12, 1), duration: 120),
            session(on: date(2026, 12, 2, hour: 9), duration: 300),
            session(on: date(2026, 12, 2, hour: 20), duration: 300),
        ]

        let progress = calculate(sessions: sessions, now: date(2026, 12, 5))

        #expect(day(1, in: progress)?.state == .practiced)
        #expect(day(2, in: progress)?.state == .goalMet)
        #expect(day(3, in: progress)?.state == MonthDay.State.none)
        #expect(day(5, in: progress)?.isToday == true)
        #expect(day(6, in: progress)?.isFuture == true)
    }

    @Test("Summary counts practiced days and time inside the month")
    func summary() {
        let sessions = [
            session(on: date(2026, 11, 30), duration: 600),
            session(on: date(2026, 12, 1), duration: 60),
            session(on: date(2026, 12, 2), duration: 60),
            session(on: date(2026, 12, 4), duration: 60),
            session(on: date(2026, 12, 5), duration: 60),
            session(on: date(2026, 12, 6), duration: 60),
        ]

        let progress = calculate(sessions: sessions, now: date(2026, 12, 6))

        #expect(progress.practicedDayCount == 5)
        #expect(progress.totalSeconds == 300)
    }

    private func calculate(sessions: [PracticeSession], now: Date) -> MonthProgress {
        MonthProgressCalculator.calculate(
            month: now,
            from: sessions,
            goalMinutes: 10,
            now: now,
            calendar: calendar
        )
    }

    private func day(_ number: Int, in progress: MonthProgress) -> MonthDay? {
        progress.cells.compactMap { $0 }.first { calendar.component(.day, from: $0.date) == number }
    }

    private func session(on completedAt: Date, duration: Int) -> PracticeSession {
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
