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
}
