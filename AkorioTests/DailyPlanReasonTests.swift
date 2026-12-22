//
//  DailyPlanReasonTests.swift
//  AkorioTests
//

import Foundation
import Testing
@testable import Akorio

struct DailyPlanReasonTests {
    private func session(
        chords: [String] = [],
        finger: String? = nil,
        bpm: Int = 60,
        rating: RhythmRating? = nil
    ) -> PracticeSession {
        PracticeSession(
            durationSeconds: 60, chordTransitionCount: 0, bpm: bpm, beatsPerChord: 0,
            chordLabels: chords, fingerExerciseID: finger, fingerRating: rating
        )
    }

    @Test("A finger exercise explains whether it is new or how its tempo moves")
    func finger() throws {
        let exercise = try #require(FingerExerciseCatalog.exercises.first)
        #expect(DailyPlanReason.finger(exercise, sessions: []) == .newExercise)
        let easy = session(finger: exercise.id, rating: .easy)
        #expect(DailyPlanReason.finger(exercise, sessions: [easy]) == .tempoChange(from: 60, to: 65))
        let okay = session(finger: exercise.id, rating: .okay)
        #expect(DailyPlanReason.finger(exercise, sessions: [okay]) == .untilLearned)
    }

    @Test("Chords never practiced are called new")
    func chords() {
        #expect(DailyPlanReason.chords(["Am", "Em"], sessions: []) == .allNewChords)
        let practiced = [session(chords: ["Am"])]
        #expect(DailyPlanReason.chords(["Am", "Em"], sessions: practiced) == .newChords(["Em"]))
        #expect(DailyPlanReason.chords(["Am"], sessions: practiced) == .untilLearned)
    }

    @Test("A first rhythm session is a new rhythm")
    func rhythm() {
        let plan = RhythmSessionPlanner.plan(records: [])
        #expect(DailyPlanReason.rhythm(plan, records: []) == .newRhythm)
    }
}
