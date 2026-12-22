//
//  DemoDataSection.swift
//  Akorio
//

#if DEBUG
import SwiftData
import SwiftUI

/// Debug builds only: a week of made-up practice, to see the app as a returning user does.
struct DemoDataSection: View {
    @Environment(\.modelContext) private var context
    /// Ids of the added sessions, so removing them never touches real practice.
    @AppStorage("demoSessionIDs") private var storedIDs = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: "GELİŞTİRİCİ").sectionHeaderStyle()

            Button {
                storedIDs.isEmpty ? add() : remove()
            } label: {
                Text(verbatim: storedIDs.isEmpty ? "Örnek veri ekle" : "Örnek veriyi sil")
            }
            .buttonStyle(AppSecondaryButtonStyle())
        }
    }

    private func add() {
        let sessions = Self.sessions()
        sessions.forEach(context.insert)
        try? context.save()
        storedIDs = sessions.map(\.id.uuidString).joined(separator: ",")
    }

    private func remove() {
        let ids = Set(storedIDs.split(separator: ",").map(String.init))
        let all = (try? context.fetch(FetchDescriptor<PracticeSession>())) ?? []
        all.filter { ids.contains($0.id.uuidString) }.forEach(context.delete)
        try? context.save()
        storedIDs = ""
    }

    /// Nothing is dated today, so today's plan is still to be done.
    private static func sessions(now: Date = Date(), calendar: Calendar = .autoupdatingCurrent) -> [PracticeSession] {
        func day(_ daysAgo: Int) -> Date {
            calendar.date(byAdding: .day, value: -daysAgo, to: now) ?? now
        }

        func finger(_ index: Int, bpm: Int, rating: RhythmRating, daysAgo: Int) -> PracticeSession {
            PracticeSession(
                completedAt: day(daysAgo), durationSeconds: 60, chordTransitionCount: 0, bpm: bpm,
                beatsPerChord: 0, chordLabels: [], fingerExerciseID: FingerExerciseCatalog.exercises[index].id,
                fingerRating: rating
            )
        }

        func chords(_ labels: [String], minutes: Int, daysAgo: Int) -> PracticeSession {
            PracticeSession(
                completedAt: day(daysAgo), durationSeconds: minutes * 60, chordTransitionCount: minutes * 15,
                bpm: 70, beatsPerChord: 4, chordLabels: labels
            )
        }

        func rhythm(bpm: Int, daysAgo: Int) -> PracticeSession {
            PracticeSession(
                completedAt: day(daysAgo), durationSeconds: 270, chordTransitionCount: 0, bpm: bpm,
                beatsPerChord: 0, chordLabels: [], rhythmPatternID: RhythmCatalog.patterns[0].id
            )
        }

        return [
            finger(0, bpm: 60, rating: .okay, daysAgo: 7),
            finger(0, bpm: 60, rating: .okay, daysAgo: 6),
            finger(0, bpm: 65, rating: .easy, daysAgo: 4),
            finger(1, bpm: 60, rating: .easy, daysAgo: 1),
            chords(["Am", "Em"], minutes: 3, daysAgo: 7),
            chords(["Am", "Em"], minutes: 4, daysAgo: 5),
            chords(["Am", "Em"], minutes: 3, daysAgo: 3),
            chords(["Dm", "Am"], minutes: 5, daysAgo: 2),
            rhythm(bpm: 55, daysAgo: 6),
            rhythm(bpm: 60, daysAgo: 2),
            rhythm(bpm: 65, daysAgo: 1),
        ]
    }
}
#endif
