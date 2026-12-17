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
    let isDone: Bool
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
        let amounts = amounts(goalMinutes: goalMinutes, earlierSessions: earlier)

        var items = [DailyPlanItem(
            kind: .finger,
            minutes: amounts.fingerSessions * fingerSessionMinutes,
            isDone: today.count { $0.kind == .finger } >= amounts.fingerSessions
        )]

        if amounts.chordMinutes > 0 {
            let practicedSeconds = today.filter { $0.kind == .chord }.reduce(0) { $0 + $1.durationSeconds }
            items.append(DailyPlanItem(
                kind: .chord,
                minutes: amounts.chordMinutes,
                isDone: practicedSeconds >= amounts.chordMinutes * 60
            ))
        }

        if amounts.rhythmSessions > 0 {
            items.append(DailyPlanItem(
                kind: .rhythm,
                minutes: amounts.rhythmSessions * rhythmSessionMinutes,
                isDone: today.count { $0.kind == .rhythm } >= amounts.rhythmSessions
            ))
        }

        return DailyPlan(items: items)
    }

    private struct Amounts {
        let fingerSessions: Int
        let chordMinutes: Int
        let rhythmSessions: Int
    }

    private static func amounts(goalMinutes: Int, earlierSessions: [PracticeSession]) -> Amounts {
        let fingerSessions = goalMinutes >= 20 ? 2 : 1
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
