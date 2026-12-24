//
//  PracticeSession.swift
//  Akorio
//
//  Created by Begüm Arıcı on 03.10.2026.
//

import Foundation
import SwiftData

@Model
final class PracticeSession {
    var id: UUID
    var completedAt: Date
    var durationSeconds: Int
    var chordTransitionCount: Int
    var bpm: Int
    var beatsPerChord: Int
    var chordLabels: [String]
    var targetDurationMinutes: Int? = nil
    var goalCompleted: Bool = false
    /// Set for guided rhythm sessions; `bpm` then holds the tempo the next session starts from.
    var rhythmPatternID: String? = nil
    var rhythmTargetReached: Bool = false
    /// Set for finished finger exercise sessions.
    var fingerExerciseID: String? = nil
    /// How the finger exercise felt; `RhythmRating.rawValue`. Unset when the summary was left unrated.
    var fingerRatingRaw: String? = nil

    init(
        completedAt: Date = Date(),
        durationSeconds: Int,
        chordTransitionCount: Int,
        bpm: Int,
        beatsPerChord: Int,
        chordLabels: [String],
        targetDurationMinutes: Int? = nil,
        goalCompleted: Bool = false,
        rhythmPatternID: String? = nil,
        rhythmTargetReached: Bool = false,
        fingerExerciseID: String? = nil,
        fingerRating: RhythmRating? = nil
    ) {
        self.id = UUID()
        self.completedAt = completedAt
        self.durationSeconds = durationSeconds
        self.chordTransitionCount = chordTransitionCount
        self.bpm = bpm
        self.beatsPerChord = beatsPerChord
        self.chordLabels = chordLabels
        self.targetDurationMinutes = targetDurationMinutes
        self.goalCompleted = goalCompleted
        self.rhythmPatternID = rhythmPatternID
        self.rhythmTargetReached = rhythmTargetReached
        self.fingerExerciseID = fingerExerciseID
        self.fingerRatingRaw = fingerRating?.rawValue
    }

    var fingerRating: RhythmRating? {
        get { fingerRatingRaw.flatMap(RhythmRating.init(rawValue:)) }
        set { fingerRatingRaw = newValue?.rawValue }
    }

    var kind: PracticeKind {
        if fingerExerciseID != nil { return .finger }
        return rhythmPatternID != nil ? .rhythm : .chord
    }

    static var rhythmHistory: FetchDescriptor<PracticeSession> {
        FetchDescriptor(
            predicate: #Predicate { $0.rhythmPatternID != nil },
            sortBy: [SortDescriptor(\.completedAt, order: .reverse)]
        )
    }

    static var fingerHistory: FetchDescriptor<PracticeSession> {
        FetchDescriptor(
            predicate: #Predicate { $0.fingerExerciseID != nil },
            sortBy: [SortDescriptor(\.completedAt, order: .reverse)]
        )
    }

    var rhythmRecord: RhythmPracticeRecord? {
        rhythmPatternID.map { RhythmPracticeRecord(patternID: $0, bpm: bpm, completedAt: completedAt, targetReached: rhythmTargetReached) }
    }
}

struct PracticeStatistics {
    let currentStreak: Int
    let totalDurationSeconds: Int
    let completedSessionCount: Int

    var totalDurationText: String {
        let totalMinutes = totalDurationSeconds / 60
        let hours = totalMinutes / 60
        guard hours > 0 else { return String(format: String(localized: "%lld dk"), totalMinutes) }
        return String(format: String(localized: "%lld sa %lld dk"), hours, totalMinutes % 60)
    }
}

enum ReviewRequestPolicy {
    static let minimumCompletedSessionCount = 5

    static func isEligible(
        completedSessionCount: Int,
        hasRequestedReview: Bool
    ) -> Bool {
        completedSessionCount >= minimumCompletedSessionCount && !hasRequestedReview
    }
}

enum PracticeStatisticsCalculator {
    static func calculate(
        from sessions: [PracticeSession],
        now: Date = Date(),
        calendar: Calendar = .autoupdatingCurrent
    ) -> PracticeStatistics {
        let totalDuration = sessions.reduce(0) { $0 + $1.durationSeconds }
        let practiceDays = Set(sessions.map { calendar.startOfDay(for: $0.completedAt) })
        let today = calendar.startOfDay(for: now)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)
        let latestDay = practiceDays.max()

        guard let latestDay, latestDay == today || latestDay == yesterday else {
            return PracticeStatistics(
                currentStreak: 0,
                totalDurationSeconds: totalDuration,
                completedSessionCount: sessions.count
            )
        }

        var streak = 0
        var cursor = latestDay

        while practiceDays.contains(cursor) {
            streak += 1
            guard let previousDay = calendar.date(byAdding: .day, value: -1, to: cursor) else {
                break
            }
            cursor = previousDay
        }

        return PracticeStatistics(
            currentStreak: streak,
            totalDurationSeconds: totalDuration,
            completedSessionCount: sessions.count
        )
    }
}
