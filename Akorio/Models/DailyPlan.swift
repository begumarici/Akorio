//
//  DailyPlan.swift
//  Akorio
//

import Foundation

enum PracticeKind: Hashable {
    case finger
    case chord
    case rhythm
}

struct DailyPlanItem: Equatable {
    let kind: PracticeKind
    let minutes: Int
    let remainingMinutes: Int

    var isDone: Bool { remainingMinutes == 0 }
}

struct DailyPlan: Equatable {
    let items: [DailyPlanItem]

    var nextItem: DailyPlanItem? { items.first { !$0.isDone } }
}

/// Splits the daily goal into exercises. Finger and rhythm sessions have a
/// set length, so chord practice takes whatever time is left.
enum DailyPlanner {
    static let fingerSessionMinutes = 1
    static let rhythmSessionMinutes = 6

    static func plan(
        goalMinutes: Int,
        sessions: [PracticeSession],
        now: Date = Date(),
        calendar: Calendar = .autoupdatingCurrent
    ) -> DailyPlan {
        let startOfToday = calendar.startOfDay(for: now)
        let today = sessions.filter { calendar.isDate($0.completedAt, inSameDayAs: now) }
        let earlier = sessions.filter { $0.completedAt < startOfToday }
        let amounts = amounts(goalMinutes: goalMinutes, earlierSessions: earlier, calendar: calendar)

        var items = [sessionItem(.finger, count: amounts.fingerSessions, sessionMinutes: fingerSessionMinutes, today: today)]

        if amounts.chordMinutes > 0 {
            let practicedSeconds = today.filter { $0.kind == .chord }.reduce(0) { $0 + $1.durationSeconds }
            let remainingSeconds = max(0, amounts.chordMinutes * 60 - practicedSeconds)
            items.append(DailyPlanItem(
                kind: .chord,
                minutes: amounts.chordMinutes,
                remainingMinutes: (remainingSeconds + 59) / 60
            ))
        }

        if amounts.rhythmSessions > 0 {
            items.append(sessionItem(.rhythm, count: amounts.rhythmSessions, sessionMinutes: rhythmSessionMinutes, today: today))
        }

        return DailyPlan(items: items)
    }

    /// Counted in finished sessions, since their real length varies a little.
    private static func sessionItem(
        _ kind: PracticeKind,
        count: Int,
        sessionMinutes: Int,
        today: [PracticeSession]
    ) -> DailyPlanItem {
        let remaining = max(0, count - today.count { $0.kind == kind })
        return DailyPlanItem(
            kind: kind,
            minutes: count * sessionMinutes,
            remainingMinutes: remaining * sessionMinutes
        )
    }

    private struct Amounts {
        let fingerSessions: Int
        let chordMinutes: Int
        let rhythmSessions: Int
    }

    private static func amounts(goalMinutes: Int, earlierSessions: [PracticeSession], calendar: Calendar) -> Amounts {
        // A second warm-up reviews a learned exercise, so it only exists once one is learned.
        let fingerSessions = goalMinutes >= 10
            ? FingerExerciseCatalog.dailyWarmUps(after: earlierSessions, calendar: calendar).count
            : 1
        let rhythmSessions: Int

        if goalMinutes >= 30 {
            rhythmSessions = 2
        } else if goalMinutes >= 10 {
            rhythmSessions = 1
        } else if lastMainKind(in: earlierSessions) == .chord {
            // Too short for both, so they take turns.
            return Amounts(fingerSessions: fingerSessions, chordMinutes: 0, rhythmSessions: 1)
        } else {
            rhythmSessions = 0
        }

        let chordMinutes = goalMinutes
            - fingerSessions * fingerSessionMinutes
            - rhythmSessions * rhythmSessionMinutes
        return Amounts(fingerSessions: fingerSessions, chordMinutes: chordMinutes, rhythmSessions: rhythmSessions)
    }

    /// Chord or rhythm, whichever was practiced last. Finger warm-ups don't count.
    private static func lastMainKind(in sessions: [PracticeSession]) -> PracticeKind? {
        sessions
            .filter { $0.kind != .finger }
            .max { $0.completedAt < $1.completedAt }?
            .kind
    }
}
