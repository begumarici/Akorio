//
//  FingerExerciseTests.swift
//  AkorioTests
//

import Foundation
import Testing
@testable import Akorio

struct FingerExerciseTests {
    @Test func idsAreUnique() {
        let ids = FingerExerciseCatalog.exercises.map(\.id)
        #expect(Set(ids).count == ids.count)
    }

    @Test func notesFitTheGuitar() {
        for exercise in FingerExerciseCatalog.exercises {
            #expect(!exercise.notes.isEmpty, "\(exercise.id)")
            for note in exercise.notes {
                #expect((1...6).contains(note.string), "\(exercise.id)")
                #expect((1...19).contains(note.fret), "\(exercise.id)")
                #expect((1...4).contains(note.finger), "\(exercise.id)")
            }
        }
    }

    @Test func levelsGoFromEasyToHard() {
        let levels = FingerExerciseCatalog.exercises.map(\.level)
        #expect(levels == levels.sorted())
    }

    @Test func legatoPicksOnlyTheFirstNoteOnEachString() throws {
        let hammerOn = try #require(FingerExerciseCatalog.exercise(id: "hammer-on"))
        #expect(hammerOn.notes.map(\.technique) == [.pick, .hammerOn, .hammerOn, .hammerOn, .pick, .hammerOn, .hammerOn, .hammerOn])
    }

    @Test func spiderAlternatesStrings() throws {
        let spider = try #require(FingerExerciseCatalog.exercise(id: "spider-1"))
        let firstPair = spider.notes.prefix(4).map { [$0.string, $0.fret, $0.finger] }
        #expect(firstPair == [[6, 5, 1], [5, 7, 3], [6, 6, 2], [5, 8, 4]])
    }

    @Test func sixStringRunsComeBackDown() throws {
        let chromatic = try #require(FingerExerciseCatalog.exercise(id: "chromatic-up"))
        let strings = stride(from: 0, to: chromatic.notes.count, by: 4).map { chromatic.notes[$0].string }
        #expect(strings == [6, 5, 4, 3, 2, 1, 2, 3, 4, 5, 6])
    }

    @Test func sessionsHaveSimilarLength() {
        for exercise in FingerExerciseCatalog.exercises {
            let notes = exercise.notes.count * exercise.repetitions
            #expect((64...96).contains(notes), "\(exercise.id)")
        }
    }

    @Test func durationFollowsTempo() throws {
        let trill = try #require(FingerExerciseCatalog.exercise(id: "trill-1-2"))
        #expect(trill.repetitions == 8)
        #expect(trill.duration(atBPM: 60) == 64)
        #expect(trill.duration(atBPM: 120) == 32)
    }

    @Test func startsAtTheLatestSavedTempo() throws {
        let trill = try #require(FingerExerciseCatalog.exercise(id: "trill-1-2"))
        let sessions = [
            PracticeSession(durationSeconds: 60, chordTransitionCount: 0, bpm: 90, beatsPerChord: 0, chordLabels: [], fingerExerciseID: "spider-1"),
            PracticeSession(durationSeconds: 60, chordTransitionCount: 0, bpm: 72, beatsPerChord: 0, chordLabels: [], fingerExerciseID: "trill-1-2"),
            PracticeSession(durationSeconds: 60, chordTransitionCount: 0, bpm: 64, beatsPerChord: 0, chordLabels: [], fingerExerciseID: "trill-1-2"),
        ]
        #expect(trill.startingBPM(from: sessions) == 72)
    }

    @Test("A new exercise starts at the suggested tempo")
    func startsAtTheSuggestedTempo() throws {
        let trill = try #require(FingerExerciseCatalog.exercises.first)
        #expect(trill.startingBPM(from: []) == trill.suggestedBPM)
    }

    @Test("The rating of the last session moves the next tempo", arguments: [
        (RhythmRating.easy, 65), (.okay, 60), (.hard, 55),
    ])
    func ratingMovesTheTempo(rating: RhythmRating, expected: Int) throws {
        let exercise = try #require(FingerExerciseCatalog.exercises.first)
        let sessions = [finished(exercise, bpm: 60, rating: rating)]
        #expect(exercise.startingBPM(from: sessions) == expected)
    }

    @Test("The tempo stops climbing 20 above the suggested tempo")
    func tempoHasACeiling() throws {
        let exercise = try #require(FingerExerciseCatalog.exercises.first)
        #expect(exercise.maxBPM == exercise.suggestedBPM + 20)
        #expect(exercise.nextBPM(exercise.maxBPM - 5, after: .easy) == exercise.maxBPM)
        #expect(exercise.nextBPM(exercise.maxBPM, after: .easy) == exercise.maxBPM)
        #expect(exercise.nextBPM(exercise.maxBPM, after: .hard) == exercise.maxBPM - 5)
        #expect(exercise.nextBPM(120, after: .easy) == 120)
    }

    @Test("Two okay sessions in a row at the same tempo step the tempo up")
    func twoOkaySessionsStepUp() throws {
        let exercise = try #require(FingerExerciseCatalog.exercises.first)
        let okay = finished(exercise, bpm: 55, rating: .okay)

        // Newest first.
        #expect(exercise.startingBPM(from: [okay]) == 55)
        #expect(exercise.startingBPM(from: [okay, finished(exercise, bpm: 55, rating: .okay)]) == 60)
        // A different tempo or rating in between breaks the streak.
        #expect(exercise.startingBPM(from: [okay, finished(exercise, bpm: 50, rating: .okay)]) == 55)
        #expect(exercise.startingBPM(from: [okay, finished(exercise, bpm: 55, rating: .hard)]) == 55)
        // The session being rated counts against the one before it.
        #expect(exercise.nextBPM(55, after: .okay, previous: okay) == 60)
        #expect(exercise.nextBPM(55, after: .okay, previous: nil) == 55)
    }

    @Test("A second warm-up only exists once an exercise is learned, and reviews it")
    func dailyWarmUps() throws {
        let catalog = FingerExerciseCatalog.exercises
        let calendar = Calendar.current
        let days = try [3, 2, 1].map { try #require(calendar.date(byAdding: .day, value: -$0, to: Date())) }

        #expect(FingerExerciseCatalog.dailyWarmUps(after: []) == [catalog[0]])

        let learned = days.map { finished(catalog[0], on: $0) }.reversed() as [PracticeSession]
        #expect(FingerExerciseCatalog.dailyWarmUps(after: learned) == [catalog[1], catalog[0]])
    }

    @Test("Today's warm-ups follow one another and hold still as the day goes on")
    func todaysWarmUps() throws {
        let catalog = FingerExerciseCatalog.exercises
        let calendar = Calendar.current
        let earlier = try [3, 2, 1].map { try #require(calendar.date(byAdding: .day, value: -$0, to: Date())) }
            .map { finished(catalog[0], on: $0) }
            .reversed() as [PracticeSession]

        #expect(FingerExerciseCatalog.todaysWarmUp(after: earlier) == catalog[1])
        #expect(FingerExerciseCatalog.todaysWarmUp(after: [finished(catalog[1])] + earlier) == catalog[0])
        // Both are done: the review exercise stays rather than running out.
        #expect(FingerExerciseCatalog.todaysWarmUp(after: [finished(catalog[0]), finished(catalog[1])] + earlier) == catalog[0])
    }

    @Test("Sessions rated hard don't count towards learning")
    func hardSessionsDontCount() throws {
        let first = FingerExerciseCatalog.exercises[0]
        let yesterday = try #require(Calendar.current.date(byAdding: .day, value: -1, to: Date()))
        let sessions = [
            finished(first, rating: .hard), finished(first, rating: .easy), finished(first, rating: .hard, on: yesterday),
        ]
        #expect(!FingerExerciseCatalog.isLearned(first, in: sessions))
    }

    @Test("Learning needs one session at the suggested tempo")
    func learningNeedsTheSuggestedTempo() throws {
        let first = FingerExerciseCatalog.exercises[0]
        let yesterday = try #require(Calendar.current.date(byAdding: .day, value: -1, to: Date()))
        let slow = first.suggestedBPM - 5
        let climbing = [finished(first, bpm: slow), finished(first, bpm: slow), finished(first, bpm: slow, on: yesterday)]
        #expect(!FingerExerciseCatalog.isLearned(first, in: climbing))

        let arrived = [finished(first), finished(first, bpm: slow), finished(first, bpm: slow, on: yesterday)]
        #expect(FingerExerciseCatalog.isLearned(first, in: arrived))
    }

    @Test("The warm-up stays on an exercise until it is learned")
    func nextWarmUpStaysUntilLearned() throws {
        let catalog = FingerExerciseCatalog.exercises
        let first = catalog[0]
        let day = Calendar.current.startOfDay(for: Date())
        let yesterday = try #require(Calendar.current.date(byAdding: .day, value: -1, to: day))

        #expect(FingerExerciseCatalog.nextWarmUp(after: []) == first)
        // Three sessions on one day aren't enough.
        #expect(FingerExerciseCatalog.nextWarmUp(after: [finished(first), finished(first), finished(first)]) == first)
        // Two sessions over two days aren't enough either.
        #expect(FingerExerciseCatalog.nextWarmUp(after: [finished(first), finished(first, on: yesterday)]) == first)
        #expect(FingerExerciseCatalog.nextWarmUp(after: [finished(first), finished(first), finished(first, on: yesterday)]) == catalog[1])
    }

    @Test("Sessions below the suggested tempo don't count towards learning")
    func slowSessionsDontCount() throws {
        let first = FingerExerciseCatalog.exercises[0]
        let yesterday = try #require(Calendar.current.date(byAdding: .day, value: -1, to: Date()))
        let slow = [
            finished(first, bpm: first.suggestedBPM - 10),
            finished(first, bpm: first.suggestedBPM - 10),
            finished(first, bpm: first.suggestedBPM - 10, on: yesterday),
        ]
        #expect(!FingerExerciseCatalog.isLearned(first, in: slow))
    }

    @Test("Once everything is learned the exercise practiced longest ago comes back")
    func nextWarmUpWhenAllLearned() throws {
        let calendar = Calendar.current
        let sessions = FingerExerciseCatalog.exercises.enumerated().flatMap { index, exercise in
            // The first exercise was practiced longest ago.
            let latest = calendar.date(byAdding: .day, value: -(20 - index), to: Date()) ?? Date()
            let earlier = calendar.date(byAdding: .day, value: -1, to: latest) ?? latest
            return [finished(exercise, on: latest), finished(exercise, on: latest), finished(exercise, on: earlier)]
        }.sorted { $0.completedAt > $1.completedAt }

        #expect(FingerExerciseCatalog.nextWarmUp(after: sessions) == FingerExerciseCatalog.exercises[0])
    }

    private func finished(
        _ exercise: FingerExercise,
        bpm: Int? = nil,
        rating: RhythmRating? = nil,
        on date: Date = Date()
    ) -> PracticeSession {
        PracticeSession(
            completedAt: date, durationSeconds: 60, chordTransitionCount: 0, bpm: bpm ?? exercise.suggestedBPM,
            beatsPerChord: 0, chordLabels: [], fingerExerciseID: exercise.id, fingerRating: rating
        )
    }
}
