import Foundation
import Testing
@testable import Akorio

struct RhythmSessionTests {
    private func record(_ id: String, bpm: Int, daysAgo: Int = 0, targetReached: Bool = false) -> RhythmPracticeRecord {
        RhythmPracticeRecord(
            patternID: id,
            bpm: bpm,
            completedAt: Date(timeIntervalSince1970: 1_000_000 - Double(daysAgo) * 86_400),
            targetReached: targetReached
        )
    }

    @Test("A first session focuses on the first pattern, below its suggested tempo, with no warm-up or review")
    func firstSession() {
        let plan = RhythmSessionPlanner.plan(records: [])

        #expect(plan.focus.id == "basic-1")
        #expect(plan.startBPM == plan.focus.suggestedBPM - RhythmSessionPlanner.firstTimeSlowdown)
        #expect(plan.steps.map(\.kind) == [.focus(.muted), .focus(.oneChord), .focus(.chordChange)])
    }

    @Test("Focus moves on once the target tempo is confirmed, and resumes from the last tempo")
    func focusProgresses() {
        let basic1 = RhythmCatalog.pattern(id: "basic-1")!
        let records = [
            record("basic-2", bpm: 60),
            record("basic-1", bpm: basic1.suggestedBPM + 5, daysAgo: 1, targetReached: true),
        ]

        let plan = RhythmSessionPlanner.plan(records: records)

        #expect(plan.focus.id == "basic-2")
        #expect(plan.startBPM == 60)
        #expect(plan.isCurrentStop)
        #expect(plan.nextStop?.id == "basic-3")
    }

    @Test("Climbing to the target tempo isn't enough: the stop stays until a round at that tempo is confirmed")
    func targetNeedsConfirmation() {
        let basic1 = RhythmCatalog.pattern(id: "basic-1")!
        let records = [record("basic-1", bpm: basic1.suggestedBPM)]

        let plan = RhythmSessionPlanner.plan(records: records)

        #expect(plan.focus.id == "basic-1")
        #expect(plan.startsAtTarget)
        #expect(plan.targetProgress == 1)
    }

    @Test("The ring starts empty on a new pattern and fills as the starting tempo climbs")
    func targetProgress() {
        let basic1 = RhythmCatalog.pattern(id: "basic-1")!
        let fresh = RhythmSessionPlanner.plan(records: [])
        let halfway = RhythmSessionPlanner.plan(records: [record("basic-1", bpm: basic1.suggestedBPM - 10)])
        let slowedDown = RhythmSessionPlanner.plan(records: [record("basic-1", bpm: basic1.suggestedBPM - 25)])

        #expect(fresh.targetProgress == 0)
        #expect(abs(halfway.targetProgress - 1.0 / 3) < 0.001)
        #expect(slowedDown.targetProgress == 0)
    }

    @Test("A skipped round isn't rated: the tempo stays and the target isn't confirmed")
    @MainActor
    func skippedTargetRound() {
        let basic1 = RhythmCatalog.pattern(id: "basic-1")!
        let plan = RhythmSessionPlanner.plan(records: [record("basic-1", bpm: basic1.suggestedBPM)])
        let session = RhythmSessionController(plan: plan)

        #expect(session.isTargetRound)
        session.skip()

        #expect(session.phase == .ready)
        #expect(session.stepIndex == 1)
        #expect(session.focusBPM == plan.startBPM)
        #expect(!session.targetReached)
    }

    @Test("A pattern opened off the path isn't its current stop")
    func offPathPlan() {
        let plan = RhythmSessionPlanner.plan(focus: RhythmCatalog.pattern(id: "pop-1")!, records: [])

        #expect(!plan.isCurrentStop)
        #expect(plan.nextStop == nil)
    }

    @Test("The path only moves on from its current stop, so passing a later pattern early doesn't skip it")
    func pathStates() {
        let basic1 = RhythmCatalog.pattern(id: "basic-1")!
        let ballad1 = RhythmCatalog.pattern(id: "ballad-1")!
        let records = [
            record("basic-1", bpm: basic1.suggestedBPM, targetReached: true),
            record("ballad-1", bpm: ballad1.suggestedBPM, daysAgo: 1, targetReached: true),
        ]

        let path = RhythmSessionPlanner.path(records: records)
        let state = Dictionary(uniqueKeysWithValues: path.map { ($0.id, $0.state) })

        #expect(path.map(\.id) == RhythmCatalog.patterns.map(\.id))
        #expect(state["basic-1"] == .passed)
        #expect(state["basic-2"] == .current)
        #expect(state["ballad-1"] == .upcoming)
        #expect(path.filter { $0.state == .current }.count == 1)
        #expect(RhythmSessionPlanner.plan(records: records).focus.id == "basic-2")
    }

    @Test("Warm-up uses plain strums and review brings back the latest other pattern")
    func warmUpAndReview() {
        let records = [
            record("basic-1", bpm: 70),
            record("basic-3", bpm: 80, daysAgo: 1),
            record("basic-2", bpm: 70, daysAgo: 2),
        ]
        let focus = RhythmCatalog.pattern(id: "pop-1")!

        let plan = RhythmSessionPlanner.plan(focus: focus, records: records)

        #expect(plan.steps.first?.kind == .warmUp)
        #expect(plan.steps.first?.pattern.id == "basic-2")
        #expect(plan.steps.last?.kind == .review)
        #expect(plan.steps.last?.pattern.id == "basic-1")
        #expect(plan.steps.last?.bpm == 70)
        #expect(plan.steps.last?.chords == plan.chords.change)
        #expect(plan.steps.first?.chords.isEmpty == true)
        #expect(plan.focusRoundCount == 3)
        #expect(plan.totalSeconds == 60 + 3 * 90 + 60)
    }

    @Test("The tempo ladder moves by one step, stays in range and stops 20 above the suggested tempo")
    func tempoLadder() throws {
        let pattern = try #require(RhythmCatalog.pattern(id: "basic-1"))
        let ceiling = pattern.suggestedBPM + RhythmSessionPlanner.tempoHeadroom
        #expect(RhythmSessionPlanner.nextBPM(pattern.suggestedBPM, after: .easy, for: pattern) == pattern.suggestedBPM + 5)
        #expect(RhythmSessionPlanner.nextBPM(pattern.suggestedBPM, after: .okay, for: pattern) == pattern.suggestedBPM)
        #expect(RhythmSessionPlanner.nextBPM(pattern.suggestedBPM, after: .hard, for: pattern) == pattern.suggestedBPM - 5)
        #expect(RhythmSessionPlanner.nextBPM(40, after: .hard, for: pattern) == 40)
        #expect(RhythmSessionPlanner.nextBPM(ceiling, after: .easy, for: pattern) == ceiling)
        #expect(RhythmSessionPlanner.nextBPM(ceiling + 10, after: .hard, for: pattern) == ceiling + 5)
    }

    @Test("Two okay ratings in a row step the tempo up")
    func twoOkayRatingsStepUp() throws {
        let pattern = try #require(RhythmCatalog.pattern(id: "basic-1"))
        #expect(RhythmSessionPlanner.nextBPM(60, after: .okay, previous: .okay, for: pattern) == 65)
        #expect(RhythmSessionPlanner.nextBPM(60, after: .okay, previous: .easy, for: pattern) == 60)
        #expect(RhythmSessionPlanner.nextBPM(60, after: .hard, previous: .okay, for: pattern) == 55)
    }

    @Test("Once every pattern is mastered, the longest-unpractised one comes back")
    func allMastered() {
        let patterns = RhythmCatalog.patterns
        let records = patterns.enumerated().map { index, pattern in
            record(pattern.id, bpm: pattern.suggestedBPM, daysAgo: patterns.count - index, targetReached: true)
        }

        #expect(RhythmSessionPlanner.plan(records: records).focus.id == patterns[0].id)
        #expect(RhythmSessionPlanner.path(records: records).filter { $0.state == .upcoming }.isEmpty)
    }

    @Test("Chord rounds carry the level's default chords, or the user's own when set")
    func chordRounds() throws {
        let focus = try #require(RhythmCatalog.pattern(id: "basic-2"))

        let defaults = RhythmSessionPlanner.plan(focus: focus, records: [])
        let rounds = defaults.steps.filter(\.isFocus).map(\.chords)
        #expect(rounds == [[], ["Em"], ["Em", "Am"]])
        #expect(defaults.steps.first { $0.kind == .warmUp }?.chords.isEmpty ?? true)

        let custom = RhythmSessionChords(single: "D", change: ["D", "A"])
        let plan = RhythmSessionPlanner.plan(focus: focus, records: [], chords: custom)
        #expect(plan.steps.filter(\.isFocus).map(\.chords) == [[], ["D"], ["D", "A"]])
    }

    @Test("Default and selectable chords all have diagrams")
    func chordsHaveShapes() {
        let defaults = RhythmLevel.allCases.flatMap { RhythmSessionChords.defaults(for: $0).stored }
        for label in Set(defaults + RhythmSessionChords.choices) {
            #expect(RhythmSessionChords.choices.contains(label), "\(label)")
            #expect(ChordShapeLibrary.shape(for: label).frets.contains { $0 != nil }, "\(label)")
        }
    }

    @Test("Session chords survive the stored round trip and reject malformed rows")
    func chordStorage() {
        let chords = RhythmSessionChords(single: "G", change: ["G", "C"])
        #expect(RhythmSessionChords(stored: chords.stored) == chords)
        #expect(RhythmSessionChords(stored: []) == nil)
        #expect(RhythmSessionChords(stored: ["G", "C"]) == nil)
    }
}
