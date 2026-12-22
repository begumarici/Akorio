//
//  FingerExerciseCatalog.swift
//  Akorio
//

import Foundation

/// Built-in exercises, easiest first. Most sit around the 5th fret, where the frets
/// are close enough for one finger per fret.
enum FingerExerciseCatalog {
    /// A single run doesn't teach an exercise: it needs this many finished sessions that
    /// weren't rated hard, spread over at least `learnedMinimumDays` days, and one of them
    /// must have reached the suggested tempo.
    static let learnedMinimumSessions = 3
    static let learnedMinimumDays = 2

    /// The first exercise on the path that isn't learned yet, so the same one comes back
    /// until it sticks. Once all are learned, the one practiced longest ago.
    /// `sessions` is newest first.
    static func nextWarmUp(
        after sessions: [PracticeSession],
        calendar: Calendar = .autoupdatingCurrent
    ) -> FingerExercise {
        if let next = exercises.first(where: { !isLearned($0, in: sessions, calendar: calendar) }) {
            return next
        }

        let lastPracticed = exercises.reduce(into: [String: Date]()) { result, exercise in
            result[exercise.id] = sessions.first { $0.fingerExerciseID == exercise.id }?.completedAt
        }
        return exercises.min { (lastPracticed[$0.id] ?? .distantPast) < (lastPracticed[$1.id] ?? .distantPast) } ?? exercises[0]
    }

    /// Today's warm-ups: the exercise being learned, then a learned one for review. Only a
    /// learned exercise can be reviewed, so a new user gets one. Chosen from sessions before
    /// today, so the list holds still while the day's sessions come in.
    static func dailyWarmUps(
        after earlierSessions: [PracticeSession],
        calendar: Calendar = .autoupdatingCurrent
    ) -> [FingerExercise] {
        let current = nextWarmUp(after: earlierSessions, calendar: calendar)
        let lastPracticed = exercises.reduce(into: [String: Date]()) { result, exercise in
            result[exercise.id] = earlierSessions.first { $0.fingerExerciseID == exercise.id }?.completedAt
        }
        let review = exercises
            .filter { $0.id != current.id && isLearned($0, in: earlierSessions, calendar: calendar) }
            .min { (lastPracticed[$0.id] ?? .distantPast) < (lastPracticed[$1.id] ?? .distantPast) }
        return [current] + (review.map { [$0] } ?? [])
    }

    /// The exercise for the next warm-up session today, by how many are already done.
    /// `sessions` is newest first.
    static func todaysWarmUp(
        after sessions: [PracticeSession],
        now: Date = Date(),
        calendar: Calendar = .autoupdatingCurrent
    ) -> FingerExercise {
        let startOfToday = calendar.startOfDay(for: now)
        let earlier = sessions.filter { $0.completedAt < startOfToday }
        let doneToday = sessions.count { $0.kind == .finger && calendar.isDate($0.completedAt, inSameDayAs: now) }
        let warmUps = dailyWarmUps(after: earlier, calendar: calendar)
        return warmUps[min(doneToday, warmUps.count - 1)]
    }

    static func isLearned(
        _ exercise: FingerExercise,
        in sessions: [PracticeSession],
        calendar: Calendar = .autoupdatingCurrent
    ) -> Bool {
        let comfortable = sessions.filter { $0.fingerExerciseID == exercise.id && $0.fingerRating != .hard }
        let days = Set(comfortable.map { calendar.startOfDay(for: $0.completedAt) })
        let reachedTempo = comfortable.contains { $0.bpm >= exercise.suggestedBPM }
        return reachedTempo && comfortable.count >= learnedMinimumSessions && days.count >= learnedMinimumDays
    }

    static let exercises: [FingerExercise] = [
        FingerExercise(
            id: "chromatic-single",
            title: String(localized: "Kromatik 1-2-3-4 · Tek tel"),
            hint: String(localized: "Her parmak bir perdeye basar."),
            level: .beginner, suggestedBPM: 60,
            notes: run(strings: [6], frets: [5, 6, 7, 8], fingers: [1, 2, 3, 4])
        ),
        FingerExercise(
            id: "chromatic-up",
            title: String(localized: "Kromatik 1-2-3-4 · Altı tel"),
            hint: String(localized: "Kalın telden ince tele doğru her telde 1-2-3-4."),
            level: .beginner, suggestedBPM: 60,
            notes: run(strings: roundTrip([6, 5, 4, 3, 2, 1]), frets: [5, 6, 7, 8], fingers: [1, 2, 3, 4])
        ),
        FingerExercise(
            id: "trill-1-2",
            title: String(localized: "Tril 1-2"),
            hint: String(localized: "İki parmak sırayla basar, diğerleri telin yakınında bekler."),
            level: .beginner, suggestedBPM: 60,
            notes: trill(fingers: 1, 2)
        ),
        FingerExercise(
            id: "trill-1-3",
            title: String(localized: "Tril 1-3"),
            hint: String(localized: "İki parmak sırayla basar, diğerleri telin yakınında bekler."),
            level: .beginner, suggestedBPM: 60,
            notes: trill(fingers: 1, 3)
        ),

        FingerExercise(
            id: "chromatic-down",
            title: String(localized: "Kromatik 4-3-2-1 · Ters"),
            hint: String(localized: "İnce telden kalın tele doğru serçe parmakla başla."),
            level: .intermediate, suggestedBPM: 60,
            notes: run(strings: [1, 2, 3, 4, 5, 6], frets: [8, 7, 6, 5], fingers: [4, 3, 2, 1])
        ),
        FingerExercise(
            id: "spider-1",
            title: String(localized: "Örümcek 1-3 / 2-4"),
            hint: String(localized: "İki parmak bir telde, iki parmak yan telde. Parmakları sadece sırası gelince kaldır."),
            level: .intermediate, suggestedBPM: 60,
            notes: spider(fingers: [1, 3, 2, 4])
        ),
        FingerExercise(
            id: "order-1324",
            title: String(localized: "Parmak sırası 1-3-2-4"),
            hint: String(localized: "Her telde 1-3-2-4 sırasıyla bas."),
            level: .intermediate, suggestedBPM: 60,
            notes: run(strings: roundTrip([6, 5, 4, 3, 2, 1]), frets: [5, 7, 6, 8], fingers: [1, 3, 2, 4])
        ),
        FingerExercise(
            id: "hammer-on",
            title: String(localized: "Hammer-on 1-2-3-4"),
            hint: String(localized: "İlk notaya pena vur, diğerlerinde parmağı tele çekiç gibi indir."),
            level: .intermediate, suggestedBPM: 60,
            notes: legato(strings: [3, 2], frets: [5, 6, 7, 8], fingers: [1, 2, 3, 4], technique: .hammerOn)
        ),
        FingerExercise(
            id: "pull-off",
            title: String(localized: "Pull-off 4-3-2-1"),
            hint: String(localized: "İlk notaya pena vur, diğerlerinde parmağı teli hafifçe çekerek kaldır."),
            level: .intermediate, suggestedBPM: 60,
            notes: legato(strings: [2, 3], frets: [8, 7, 6, 5], fingers: [4, 3, 2, 1], technique: .pullOff)
        ),
        FingerExercise(
            id: "trill-2-4",
            title: String(localized: "Tril 2-4"),
            hint: String(localized: "İki parmak sırayla basar, diğerleri telin yakınında bekler."),
            level: .intermediate, suggestedBPM: 60,
            notes: trill(fingers: 2, 4)
        ),

        FingerExercise(
            id: "chromatic-shift",
            title: String(localized: "Kayan kromatik"),
            hint: String(localized: "Her 1-2-3-4'ten sonra elini bir perde yukarı kaydır."),
            level: .advanced, suggestedBPM: 60,
            notes: [5, 6, 7, 8].flatMap { start in
                run(strings: [6], frets: Array(start...start + 3), fingers: [1, 2, 3, 4])
            }
        ),
        FingerExercise(
            id: "spider-2",
            title: String(localized: "Örümcek 1-4 / 2-3"),
            hint: String(localized: "İki parmak bir telde, iki parmak yan telde. Parmakları sadece sırası gelince kaldır."),
            level: .advanced, suggestedBPM: 60,
            notes: spider(fingers: [1, 4, 2, 3])
        ),
        FingerExercise(
            id: "order-1423",
            title: String(localized: "Parmak sırası 1-4-2-3"),
            hint: String(localized: "Her telde 1-4-2-3 sırasıyla bas."),
            level: .advanced, suggestedBPM: 60,
            notes: run(strings: roundTrip([6, 5, 4, 3, 2, 1]), frets: [5, 8, 6, 7], fingers: [1, 4, 2, 3])
        ),
        FingerExercise(
            id: "trill-3-4",
            title: String(localized: "Tril 3-4"),
            hint: String(localized: "İki parmak sırayla basar, diğerleri telin yakınında bekler."),
            level: .advanced, suggestedBPM: 60,
            notes: trill(fingers: 3, 4)
        ),
        FingerExercise(
            id: "stretch",
            title: String(localized: "Esneme"),
            hint: String(localized: "1. ve 2. parmak arasında bir perde boşluk var. Elin ağrırsa dur."),
            level: .advanced, suggestedBPM: 50,
            notes: run(strings: roundTrip([6, 5, 4, 3, 2, 1]), frets: [12, 14, 15, 16], fingers: [1, 2, 3, 4])
        ),
    ]

    static func exercise(id: String) -> FingerExercise? {
        exercises.first { $0.id == id }
    }

    /// The same fret and finger order picked on each string in turn.
    private static func run(strings: [Int], frets: [Int], fingers: [Int]) -> [FingerNote] {
        strings.flatMap { string in
            zip(frets, fingers).map { FingerNote(string: string, fret: $0, finger: $1, technique: .pick) }
        }
    }

    /// Picks the first note on each string; the rest sound from the fretting hand.
    private static func legato(strings: [Int], frets: [Int], fingers: [Int], technique: FingerTechnique) -> [FingerNote] {
        strings.flatMap { string in
            zip(frets, fingers).enumerated().map { index, note in
                FingerNote(string: string, fret: note.0, finger: note.1, technique: index == 0 ? .pick : technique)
            }
        }
    }

    /// Two fingers alternating on the G string, one fret per finger from the 5th fret.
    private static func trill(fingers first: Int, _ second: Int) -> [FingerNote] {
        (0..<8).map { index in
            let finger = index.isMultiple(of: 2) ? first : second
            return FingerNote(string: 3, fret: 4 + finger, finger: finger, technique: .pick)
        }
    }

    /// Climbs to the high string and back down without playing the top step twice.
    private static func roundTrip<T>(_ way: [T]) -> [T] {
        way + way.reversed().dropFirst()
    }

    /// Fingers alternate between neighbouring strings, climbing one string pair at a time and back.
    /// Fingers at even positions in `fingers` play the lower string of the pair.
    private static func spider(fingers: [Int]) -> [FingerNote] {
        roundTrip([(6, 5), (5, 4), (4, 3), (3, 2), (2, 1)]).flatMap { low, high in
            fingers.enumerated().map { index, finger in
                FingerNote(string: index.isMultiple(of: 2) ? low : high, fret: 4 + finger, finger: finger, technique: .pick)
            }
        }
    }
}
