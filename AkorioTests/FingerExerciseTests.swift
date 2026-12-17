//
//  FingerExerciseTests.swift
//  AkorioTests
//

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
        #expect(trill.startingBPM(from: []) == trill.suggestedBPM)
    }

    @Test("The warm-up moves to the next exercise on the same level and wraps around")
    func nextWarmUp() throws {
        let level = FingerExerciseCatalog.exercises.filter { $0.level == .intermediate }
        let first = try #require(level.first)
        let last = try #require(level.last)

        #expect(FingerExerciseCatalog.nextWarmUp(after: []) == FingerExerciseCatalog.exercises[0])
        #expect(FingerExerciseCatalog.nextWarmUp(after: [finished(first)]) == level[1])
        #expect(FingerExerciseCatalog.nextWarmUp(after: [finished(last), finished(first)]) == first)
    }

    private func finished(_ exercise: FingerExercise) -> PracticeSession {
        PracticeSession(
            durationSeconds: 60, chordTransitionCount: 0, bpm: 60,
            beatsPerChord: 0, chordLabels: [], fingerExerciseID: exercise.id
        )
    }
}
