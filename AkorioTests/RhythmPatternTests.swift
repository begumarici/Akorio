import Testing
@testable import Akorio

struct RhythmPatternTests {
    private let patterns = RhythmCatalog.patterns

    @Test("Stepping through the catalog wraps around at both ends")
    func stepWraps() {
        let first = patterns[0]
        let last = patterns[patterns.count - 1]

        #expect(RhythmCatalog.pattern(offsetBy: 1, from: first) == patterns[1])
        #expect(RhythmCatalog.pattern(offsetBy: -1, from: first) == last)
        #expect(RhythmCatalog.pattern(offsetBy: 1, from: last) == first)
    }

    @Test("Every pattern fills exactly one bar")
    func patternsFillOneBar() {
        for pattern in patterns {
            #expect(pattern.steps.count == pattern.countLabels.count, "\(pattern.id)")
        }
    }

    @Test("Pattern ids are unique and each style is numbered from one without gaps")
    func idsAndNumbering() {
        #expect(Set(patterns.map(\.id)).count == patterns.count)

        for style in RhythmStyle.allCases {
            let numbers = patterns.filter { $0.style == style }.map(\.number)
            #expect(!numbers.isEmpty && numbers == Array(1...numbers.count), "\(style)")
        }
    }

    @Test("Upstrokes only fall on off-beats, so the hand can keep a constant down-up motion")
    func upstrokesFollowArmMotion() {
        for pattern in patterns where pattern.subdivision.stepsPerBeat(for: pattern.meter) > 1 {
            // All-downstroke rhythms (rock eighths) deliberately skip the up motion.
            let alternates = pattern.steps.contains { $0.stroke == .up }
            for (index, step) in pattern.steps.enumerated() {
                if step.stroke == .up {
                    #expect(index % 2 == 1, "\(pattern.id) step \(index)")
                }
                if alternates && (step.stroke == .down || step.stroke == .mutedDown) {
                    #expect(index % 2 == 0, "\(pattern.id) step \(index)")
                }
            }
        }
    }

    @Test("The catalog runs from beginner to advanced")
    func teachingOrder() {
        let levels = patterns.map(\.level)
        #expect(levels == levels.sorted())
    }

    @Test("The first beat is accented, and 6/8 also accents beat four")
    func accents() throws {
        let pop = try #require(RhythmCatalog.pattern(id: "pop-1"))
        #expect(pop.steps.indices.filter { pop.steps[$0].isAccented } == [0])

        let acoustic = try #require(RhythmCatalog.pattern(id: "acoustic-2"))
        #expect(acoustic.steps.indices.filter { acoustic.steps[$0].isAccented } == [0, 3])
    }

    @Test("Notation letters map to strokes")
    func notation() throws {
        let pop = try #require(RhythmCatalog.pattern(id: "pop-3"))
        #expect(pop.steps.map(\.stroke) == [.down, .rest, .mutedDown, .up, .rest, .up, .mutedDown, .up])
    }

    @Test("Count labels and step intervals follow the subdivision")
    func countsAndIntervals() {
        #expect(RhythmSubdivision.eighth.countLabels(for: .fourFour) == ["1", "&", "2", "&", "3", "&", "4", "&"])
        #expect(RhythmSubdivision.eighth.countLabels(for: .sixEight) == ["1", "2", "3", "4", "5", "6"])
        #expect(RhythmSubdivision.sixteenth.countLabels(for: .threeFour).count == 12)
        #expect(RhythmSubdivision.quarter.stepInterval(atBPM: 60, for: .fourFour) == 1)
        #expect(RhythmSubdivision.sixteenth.stepInterval(atBPM: 60, for: .fourFour) == 0.25)
        #expect(RhythmSubdivision.sixteenth.stepInterval(atBPM: 60, for: .sixEight) == 0.5)
    }
}
