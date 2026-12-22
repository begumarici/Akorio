import Foundation
import Testing
@testable import Akorio

@MainActor
struct DailyPlannerTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    @Test("The goal is split into finger, chord and rhythm minutes; a learned exercise adds a review warm-up", arguments: [
        (10, false, [1, 3, 6]),
        (15, false, [1, 8, 6]),
        (20, false, [1, 13, 6]),
        (10, true, [2, 2, 6]),
        (20, true, [2, 12, 6]),
        (30, true, [2, 16, 12]),
    ])
    func split(goal: Int, hasLearnedExercise: Bool, minutes: [Int]) {
        let plan = plan(goal: goal, sessions: hasLearnedExercise ? learnedExercise : [])

        #expect(plan.items.map(\.kind) == [.finger, .chord, .rhythm])
        #expect(plan.items.map(\.minutes) == minutes)
        #expect(plan.items.allSatisfy { !$0.isDone })
    }

    @Test("A five minute goal takes turns between chords and rhythm")
    func shortGoalAlternates() {
        #expect(plan(goal: 5, sessions: []).items.map(\.kind) == [.finger, .chord])
        #expect(plan(goal: 5, sessions: [session(.chord, day: 16)]).items.map(\.kind) == [.finger, .rhythm])
        #expect(plan(goal: 5, sessions: [
            session(.chord, day: 15),
            session(.rhythm, day: 16),
            session(.finger, day: 16, hour: 20),
        ]).items.map(\.kind) == [.finger, .chord])
    }

    @Test("Practicing today does not swap the five minute plan")
    func shortGoalIsStableDuringTheDay() {
        let plan = plan(goal: 5, sessions: [session(.chord, day: 17, seconds: 240)])

        #expect(plan.items.map(\.kind) == [.finger, .chord])
        #expect(plan.items.map(\.isDone) == [false, true])
    }

    @Test("Chord practice is done once the planned minutes add up")
    func chordNeedsItsMinutes() {
        let first = session(.chord, day: 17, hour: 9, seconds: 100)
        let second = session(.chord, day: 17, hour: 10, seconds: 80)

        #expect(isDone(.chord, in: plan(goal: 10, sessions: [first])) == false)
        #expect(isDone(.chord, in: plan(goal: 10, sessions: [first, second])) == true)
    }

    @Test("Remaining minutes shrink with practice and round up")
    func remainingMinutes() {
        let sessions = [session(.chord, day: 17, seconds: 100), session(.rhythm, day: 17)]

        #expect(plan(goal: 10, sessions: sessions).items.map(\.remainingMinutes) == [1, 2, 0])
        #expect(plan(goal: 30, sessions: sessions + learnedExercise).items.map(\.remainingMinutes) == [2, 15, 6])
    }

    @Test("Finger and rhythm are done by finished sessions, not by minutes")
    func sessionsAreCounted() {
        let one = [session(.finger, day: 17, seconds: 50), session(.rhythm, day: 17, seconds: 270)]

        #expect(isDone(.finger, in: plan(goal: 10, sessions: one)) == true)
        #expect(isDone(.rhythm, in: plan(goal: 10, sessions: one)) == true)
        // A learned exercise adds a second warm-up, and 30 minutes a second rhythm.
        #expect(isDone(.finger, in: plan(goal: 30, sessions: one + learnedExercise)) == false)
        #expect(isDone(.rhythm, in: plan(goal: 30, sessions: one + learnedExercise)) == false)
    }

    @Test("Yesterday's practice does not count today")
    func onlyTodayCounts() {
        let plan = plan(goal: 10, sessions: [session(.finger, day: 16, hour: 23)])

        #expect(plan.nextItem?.kind == .finger)
    }

    @Test("The next item is the first unfinished one, and none when all are done")
    func nextItem() {
        let finger = session(.finger, day: 17)
        let chord = session(.chord, day: 17, seconds: 180)
        let rhythm = session(.rhythm, day: 17)

        #expect(plan(goal: 10, sessions: [chord]).nextItem?.kind == .finger)
        #expect(plan(goal: 10, sessions: [finger, chord]).nextItem?.kind == .rhythm)
        #expect(plan(goal: 10, sessions: [finger, chord, rhythm]).nextItem == nil)
    }

    /// Three sessions of the first exercise on earlier days, so it counts as learned.
    private var learnedExercise: [PracticeSession] {
        [12, 11, 10].map { day in
            PracticeSession(
                completedAt: date(day: day, hour: 12), durationSeconds: 60, chordTransitionCount: 0,
                bpm: 60, beatsPerChord: 0, chordLabels: [], fingerExerciseID: "chromatic-single"
            )
        }
    }

    private func plan(goal: Int, sessions: [PracticeSession]) -> DailyPlan {
        DailyPlanner.plan(goalMinutes: goal, sessions: sessions, now: date(day: 17, hour: 21), calendar: calendar)
    }

    private func isDone(_ kind: PracticeKind, in plan: DailyPlan) -> Bool? {
        plan.items.first { $0.kind == kind }?.isDone
    }

    private func session(_ kind: PracticeKind, day: Int, hour: Int = 12, seconds: Int = 60) -> PracticeSession {
        PracticeSession(
            completedAt: date(day: day, hour: hour),
            durationSeconds: seconds,
            chordTransitionCount: 0,
            bpm: 80,
            beatsPerChord: 4,
            chordLabels: [],
            rhythmPatternID: kind == .rhythm ? "basic-1" : nil,
            fingerExerciseID: kind == .finger ? "chromatic" : nil
        )
    }

    private func date(day: Int, hour: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
    }
}
