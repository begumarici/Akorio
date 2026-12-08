import SwiftData
import Testing
@testable import Akorio

@MainActor
struct SettingsStoreTests {
    private func makeContext() throws -> ModelContext {
        let container = try ModelContainer(
            for: AppSettings.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        return ModelContext(container)
    }

    @Test("The settings row is created once and reused")
    func fetchOrCreateReturnsSingleRow() throws {
        let context = try makeContext()

        let first = AppSettings.fetchOrCreate(in: context)
        let second = AppSettings.fetchOrCreate(in: context)

        #expect(first === second)
        #expect(try context.fetchCount(FetchDescriptor<AppSettings>()) == 1)
    }

    @Test("Attaching a row loads its saved preferences")
    func attachReadsRecord() throws {
        let context = try makeContext()
        let record = AppSettings(
            metronomeSound: .wood,
            hapticEnabled: true,
            defaultBpm: 120,
            defaultBeatsPerChord: 2,
            showChordDiagram: true
        )
        context.insert(record)

        let store = SettingsStore()
        store.attach(record)

        #expect(store.metronomeSound == .wood)
        #expect(store.hapticEnabled)
        #expect(store.defaultBpm == 120)
        #expect(store.defaultBeatsPerChord == 2)
        #expect(store.showChordDiagram)
    }

    @Test("Changes are written through to the settings row")
    func changesPersist() throws {
        let context = try makeContext()
        let record = AppSettings.fetchOrCreate(in: context)
        let store = SettingsStore()
        store.attach(record)

        store.selectMetronomeSound(.beep)
        store.toggleHaptic()
        store.toggleShowChordDiagram()
        store.changeDefaultBpm(by: 5)
        store.changeDefaultBeatsPerChord(by: -1)

        #expect(record.metronomeSound == .beep)
        #expect(!record.hapticEnabled)
        #expect(record.showChordDiagram)
        #expect(record.defaultBpm == 85)
        #expect(record.defaultBeatsPerChord == 3)
    }

    @Test("Default tempo and beats stay inside their supported ranges")
    func defaultsAreClamped() {
        let store = SettingsStore()

        store.changeDefaultBpm(by: -1_000)
        store.changeDefaultBeatsPerChord(by: 1_000)

        #expect(store.defaultBpm == PracticeConfiguration.bpmRange.lowerBound)
        #expect(store.defaultBeatsPerChord == PracticeConfiguration.beatsPerChordRange.upperBound)
    }

    @Test("Choosing a daily goal is written through to the row")
    func selectDailyGoalWritesThrough() throws {
        let context = try makeContext()
        let record = AppSettings.fetchOrCreate(in: context)
        let store = SettingsStore()
        store.attach(record)

        #expect(store.dailyGoalMinutes == DailyGoal.defaultMinutes)

        store.selectDailyGoal(minutes: 20)

        #expect(store.dailyGoalMinutes == 20)
        #expect(record.dailyGoalMinutes == 20)
    }

    @Test("Favourite rhythms toggle and are written through to the row")
    func toggleFavoriteRhythmWritesThrough() throws {
        let context = try makeContext()
        let record = AppSettings.fetchOrCreate(in: context)
        let store = SettingsStore()
        store.attach(record)

        store.toggleFavoriteRhythm(id: "pop-1")
        store.toggleFavoriteRhythm(id: "basic-2")
        #expect(store.favoriteRhythmIDs == ["pop-1", "basic-2"])
        #expect(record.favoriteRhythmIDs == ["basic-2", "pop-1"])

        store.toggleFavoriteRhythm(id: "pop-1")
        #expect(store.favoriteRhythmIDs == ["basic-2"])
        #expect(record.favoriteRhythmIDs == ["basic-2"])
    }

    @Test("Chosen session chords are written through to the row and read back")
    func rhythmSessionChordsWriteThrough() throws {
        let context = try makeContext()
        let record = AppSettings.fetchOrCreate(in: context)
        let store = SettingsStore()
        store.attach(record)
        #expect(store.rhythmSessionChords == nil)

        store.selectRhythmSessionChords(RhythmSessionChords(single: "D", change: ["D", "A"]))
        #expect(record.rhythmSessionChords == ["D", "D", "A"])

        let reloaded = SettingsStore()
        reloaded.attach(record)
        #expect(reloaded.rhythmSessionChords == RhythmSessionChords(single: "D", change: ["D", "A"]))
    }

    @Test("Seen tips are written through to the row and read back")
    func seenTipsWriteThrough() throws {
        let context = try makeContext()
        let record = AppSettings.fetchOrCreate(in: context)
        let store = SettingsStore()
        store.attach(record)
        #expect(store.seenTips.isEmpty)

        store.markTipSeen(.rhythmSession)
        #expect(record.seenTipIDs == ["rhythmSession"])

        let reloaded = SettingsStore()
        reloaded.attach(record)
        #expect(reloaded.seenTips == [.rhythmSession])
    }
}
