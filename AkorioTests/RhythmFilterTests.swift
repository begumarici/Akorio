import Testing
@testable import Akorio

struct RhythmFilterTests {
    private let patterns = RhythmCatalog.patterns

    @Test("No filter keeps every rhythm in teaching order")
    func noFilter() {
        #expect(RhythmFilter().apply(to: patterns, favorites: []) == patterns)
    }

    @Test("Filters combine")
    func combinedFilters() {
        let filter = RhythmFilter(level: .intermediate, meter: .fourFour)
        let result = filter.apply(to: patterns, favorites: [])

        #expect(!result.isEmpty)
        #expect(result.allSatisfy { $0.level == .intermediate && $0.meter == .fourFour })
        #expect(result.count == patterns.filter { $0.level == .intermediate && $0.meter == .fourFour }.count)
    }

    @Test("Favourites only shows saved rhythms")
    func favoritesOnly() {
        let filter = RhythmFilter(favoritesOnly: true)

        #expect(filter.apply(to: patterns, favorites: []).isEmpty)
        #expect(filter.apply(to: patterns, favorites: ["pop-1", "funk-2"]).map(\.id) == ["pop-1", "funk-2"])
    }

    @Test("Hardest first puts advanced rhythms on top and keeps teaching order within a level")
    func hardestFirst() {
        let result = RhythmFilter(sort: .hardestFirst).apply(to: patterns, favorites: [])

        #expect(result.first?.level == .advanced)
        #expect(result.last?.level == .beginner)
        let advanced = patterns.filter { $0.level == .advanced }.map(\.id)
        #expect(Array(result.prefix(advanced.count)).map(\.id) == advanced)
    }

    @Test("Slowest first sorts by suggested tempo")
    func slowestFirst() {
        let bpms = RhythmFilter(sort: .slowestFirst).apply(to: patterns, favorites: []).map(\.suggestedBPM)

        #expect(bpms == bpms.sorted())
    }
}
