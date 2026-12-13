//
//  FingerPlaybackEngine.swift
//  Akorio
//

import Foundation
import Observation

/// Steps through an exercise one note per beat for its repetitions, with a
/// click on each note. The highlight and the click share this one clock.
@Observable
final class FingerPlaybackEngine {
    private(set) var isPlaying = false
    private(set) var activeNoteIndex: Int?
    /// When the last note ends, while playing; moves when the tempo changes.
    private(set) var endDate: Date?

    @ObservationIgnored private var exercise: FingerExercise?
    @ObservationIgnored private var bpm = 0
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var startDate = Date()
    @ObservationIgnored private var lastFireDate = Date()
    @ObservationIgnored private var beatCount = 0
    @ObservationIgnored private lazy var toneEngine = ToneEngine()

    private static let beatsPerBar = 4

    func start(_ exercise: FingerExercise, bpm: Int) {
        stop()
        self.exercise = exercise
        self.bpm = bpm
        isPlaying = true
        startDate = Date()
        beatCount = 0
        updateEndDate()
        fireBeat()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        isPlaying = false
        activeNoteIndex = nil
        endDate = nil
    }

    func toggle(_ exercise: FingerExercise, bpm: Int) {
        if isPlaying {
            stop()
        } else {
            start(exercise, bpm: bpm)
        }
    }

    /// The next note lands one new-tempo beat after the last one played.
    func changeTempo(to bpm: Int) {
        self.bpm = bpm
        guard isPlaying else { return }

        let interval = Self.interval(atBPM: bpm)
        startDate = lastFireDate.addingTimeInterval(-Double(beatCount - 1) * interval)
        updateEndDate()
        schedule(after: interval)
    }

    private func fireBeat() {
        guard isPlaying, let exercise, !exercise.notes.isEmpty else { return }
        let totalBeats = exercise.notes.count * exercise.repetitions
        guard beatCount < totalBeats else {
            stop()
            return
        }

        activeNoteIndex = beatCount % exercise.notes.count
        toneEngine.play(.click, accent: beatCount % Self.beatsPerBar == 0)
        let interval = Self.interval(atBPM: bpm)
        lastFireDate = startDate.addingTimeInterval(Double(beatCount) * interval)
        beatCount += 1
        schedule(after: interval)
    }

    // Scheduled from the start time rather than the last tick, so timer lateness never accumulates.
    private func schedule(after interval: TimeInterval) {
        timer?.invalidate()
        let fireDate = startDate.addingTimeInterval(Double(beatCount) * interval)
        let next = Timer(fire: fireDate, interval: 0, repeats: false) { [weak self] _ in
            self?.fireBeat()
        }
        timer = next
        RunLoop.main.add(next, forMode: .common)
    }

    private func updateEndDate() {
        guard let exercise else { return }
        let totalBeats = exercise.notes.count * exercise.repetitions
        endDate = startDate.addingTimeInterval(Double(totalBeats) * Self.interval(atBPM: bpm))
    }

    private static func interval(atBPM bpm: Int) -> TimeInterval {
        60 / Double(max(bpm, 1))
    }
}
