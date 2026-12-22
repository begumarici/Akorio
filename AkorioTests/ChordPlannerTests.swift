import Foundation
import Testing
@testable import Akorio

struct ChordPlannerTests {
    private let path = ChordPlanner.path
    private let now = Date()

    @Test("A new user starts with a pair of chords")
    func startsWithAPair() {
        #expect(ChordPlanner.dailyChords(after: []) == [path[0], path[1]])
    }

    @Test("Opening the practice for a few seconds doesn't count")
    func shortSessionsAreIgnored() {
        let hard = ["F#m", "Bm", "B", "F", "E", "A", "D", "G"]
        let sessions = (0..<5).map { session(hard, daysAgo: $0, seconds: 5) }
        #expect(ChordPlanner.dailyChords(after: sessions) == [path[0], path[1]])
    }

    @Test("A chord is learned after enough real sessions on separate days")
    func learnedNeedsSeveralDays() {
        let pair = [path[0], path[1]]
        let oneDay = [session(pair, daysAgo: 0), session(pair, daysAgo: 0), session(pair, daysAgo: 0)]
        #expect(!ChordPlanner.isLearned(path[0], in: oneDay))

        let twoDays = [session(pair, daysAgo: 0), session(pair, daysAgo: 0), session(pair, daysAgo: 1)]
        #expect(ChordPlanner.isLearned(path[0], in: twoDays))
    }

    @Test("Learned chords step aside for the next ones and come back for review")
    func growsAsChordsAreLearned() {
        let pair = [path[0], path[1]]
        let sessions = [session(pair, daysAgo: 0), session(pair, daysAgo: 0), session(pair, daysAgo: 1)]

        #expect(ChordPlanner.dailyChords(after: sessions) == [path[2], path[3], path[0], path[1]])
    }

    @Test("Only learned chords practiced longest ago are reviewed")
    func reviewsTheLongestUnpractised() {
        let first = [path[0]]
        let second = [path[1]]
        let third = [path[2]]
        let sessions = [
            session(third, daysAgo: 0), session(third, daysAgo: 1), session(third, daysAgo: 2),
            session(second, daysAgo: 3), session(second, daysAgo: 4), session(second, daysAgo: 5),
            session(first, daysAgo: 6), session(first, daysAgo: 7), session(first, daysAgo: 8),
        ]

        #expect(ChordPlanner.dailyChords(after: sessions) == [path[3], path[4], path[0], path[1]])
    }

    @Test("Chords never practiced for real are new")
    func newChords() {
        let sessions = [session([path[0]], daysAgo: 0), session([path[1]], daysAgo: 0, seconds: 5)]
        #expect(!ChordPlanner.isNew(path[0], in: sessions))
        #expect(ChordPlanner.isNew(path[1], in: sessions))
    }

    private func session(_ labels: [String], daysAgo: Int, seconds: Int = 120) -> PracticeSession {
        let date = Calendar.current.date(byAdding: .day, value: -daysAgo, to: now) ?? now
        return PracticeSession(
            completedAt: date, durationSeconds: seconds, chordTransitionCount: 0,
            bpm: 60, beatsPerChord: 4, chordLabels: labels
        )
    }
}
