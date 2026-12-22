//
//  ChordSoundTests.swift
//  AkorioTests
//

import Testing
@testable import Akorio

struct ChordSoundTests {
    @Test("A shape sounds its fretted and open strings, skipping muted ones")
    func notesOfAShape() throws {
        let aMinor = try #require(ChordShapeLibrary.shape(root: "A", quality: .minor))
        // A2 E3 A3 C4 E4
        #expect(ChordSoundEngine.midiNotes(for: aMinor) == [45, 52, 57, 60, 64])
    }
}
