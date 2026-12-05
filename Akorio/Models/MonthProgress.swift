//
//  MonthProgress.swift
//  Akorio
//

import Foundation

struct MonthDay: Equatable {
    enum State: Equatable {
        case none, practiced, goalMet
    }

    let date: Date
    let seconds: Int
    let state: State
    let isToday: Bool
    let isFuture: Bool

    var isPracticed: Bool { state != .none }
}

struct MonthProgress: Equatable {
    /// First day of the month.
    let month: Date
    /// Calendar grid cells, week by week; `nil` pads the first and last week.
    let cells: [MonthDay?]
    let practicedDayCount: Int
    let totalSeconds: Int
}

enum MonthProgressCalculator {
    static func calculate(
        month: Date,
        from sessions: [PracticeSession],
        goalMinutes: Int,
        now: Date = Date(),
        calendar: Calendar = .autoupdatingCurrent
    ) -> MonthProgress {
        let monthStart = calendar.dateInterval(of: .month, for: month)?.start ?? calendar.startOfDay(for: month)
        let dayCount = calendar.range(of: .day, in: .month, for: monthStart)?.count ?? 0
        let today = calendar.startOfDay(for: now)
        let goalSeconds = goalMinutes * 60

        var secondsByDay: [Date: Int] = [:]
        for session in sessions {
            secondsByDay[calendar.startOfDay(for: session.completedAt), default: 0] += session.durationSeconds
        }

        let days: [MonthDay] = (0..<dayCount).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: monthStart) else { return nil }
            let seconds = secondsByDay[date] ?? 0
            let state: MonthDay.State = seconds == 0 ? .none : (seconds >= goalSeconds ? .goalMet : .practiced)
            return MonthDay(date: date, seconds: seconds, state: state, isToday: date == today, isFuture: date > today)
        }

        let weekday = calendar.component(.weekday, from: monthStart)
        let leading = (weekday - calendar.firstWeekday + 7) % 7
        var cells: [MonthDay?] = Array(repeating: nil, count: leading) + days.map { $0 }
        if cells.count % 7 != 0 {
            cells += Array(repeating: nil, count: 7 - cells.count % 7)
        }

        return MonthProgress(
            month: monthStart,
            cells: cells,
            practicedDayCount: days.filter(\.isPracticed).count,
            totalSeconds: days.reduce(0) { $0 + $1.seconds }
        )
    }
}
