//
//  DailyProgress.swift
//  Akorio
//

import Foundation

enum DailyGoal {
    static let defaultMinutes = 10
    static let options = [5, 10, 15, 20, 30]
}

struct DayProgress: Equatable {
    let day: Date
    let seconds: Int
}

struct DailyProgress: Equatable {
    let todaySeconds: Int
    let goalMinutes: Int
    /// The last seven days, oldest first, ending with today.
    let week: [DayProgress]

    var goalSeconds: Int { goalMinutes * 60 }
    var fraction: Double { goalSeconds > 0 ? min(1, Double(todaySeconds) / Double(goalSeconds)) : 0 }
    var isGoalMet: Bool { todaySeconds >= goalSeconds }
}

enum DailyProgressCalculator {
    static func calculate(
        from sessions: [PracticeSession],
        goalMinutes: Int,
        now: Date = Date(),
        calendar: Calendar = .autoupdatingCurrent
    ) -> DailyProgress {
        let today = calendar.startOfDay(for: now)
        let days = (0..<7).reversed().compactMap { calendar.date(byAdding: .day, value: -$0, to: today) }

        var secondsByDay: [Date: Int] = [:]
        for session in sessions {
            secondsByDay[calendar.startOfDay(for: session.completedAt), default: 0] += session.durationSeconds
        }

        return DailyProgress(
            todaySeconds: secondsByDay[today] ?? 0,
            goalMinutes: goalMinutes,
            week: days.map { DayProgress(day: $0, seconds: secondsByDay[$0] ?? 0) }
        )
    }
}
