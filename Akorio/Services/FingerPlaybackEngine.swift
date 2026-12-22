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
    private(set) var isFinished = false
    private(set) var activeNoteIndex: Int?
    /// When the last note ends, while playing; moves when the tempo changes.
    private(set) var endDate: Date?
    private(set) var pausedRemaining: TimeInterval?
    /// Time actually spent playing, pauses left out.
    private(set) var playedTime: TimeInterval = 0

    @ObservationIgnored private var exercise: FingerExercise?
    @ObservationIgnored private var bpm = 0
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var startDate = Date()
    @ObservationIgnored private var lastFireDate = Date()
    @ObservationIgnored private var beatCount = 0
    @ObservationIgnored private var segmentStart: Date?
    @ObservationIgnored private lazy var toneEngine = ToneEngine()

    private static let beatsPerBar = 4

    var hasStarted: Bool { isPlaying || pausedRemaining != nil || isFinished }

    /// Time left in the session, or nil before it starts.
    func remaining(at date: Date) -> TimeInterval? {
        if let endDate { return max(0, endDate.timeIntervalSince(date)) }
        return pausedRemaining
    }

    func start(_ exercise: FingerExercise, bpm: Int) {
        stop()
        self.exercise = exercise
        self.bpm = bpm
        beatCount = 0
        playedTime = 0
        isFinished = false
        resume()
    }

    /// Keeps the place: resuming plays the next note straight away.
    func pause() {
        guard isPlaying else { return }
        closeSegment()
        timer?.invalidate()
        timer = nil
        isPlaying = false
        endDate = nil
        pausedRemaining = remainingBeatsTime()
    }

    func resume() {
        guard !isPlaying, exercise != nil else { return }
        isPlaying = true
        pausedRemaining = nil
        segmentStart = Date()
        startDate = Date().addingTimeInterval(-Double(beatCount) * Self.interval(atBPM: bpm))
        updateEndDate()
        fireBeat()
    }

    func stop() {
        closeSegment()
        timer?.invalidate()
        timer = nil
        isPlaying = false
        activeNoteIndex = nil
        endDate = nil
        pausedRemaining = nil
    }

    /// The next note lands one new-tempo beat after the last one played.
    func changeTempo(to bpm: Int) {
        guard bpm != self.bpm else { return }
        self.bpm = bpm
        if pausedRemaining != nil {
            pausedRemaining = remainingBeatsTime()
        }
        guard isPlaying else { return }

        let interval = Self.interval(atBPM: bpm)
        startDate = lastFireDate.addingTimeInterval(-Double(beatCount - 1) * interval)
        updateEndDate()
        schedule(after: interval)
    }

    private func fireBeat() {
        guard isPlaying, let exercise, !exercise.notes.isEmpty else { return }
        guard beatCount < totalBeats else {
            stop()
            isFinished = true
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

    private func closeSegment() {
        guard let segmentStart else { return }
        playedTime += Date().timeIntervalSince(segmentStart)
        self.segmentStart = nil
    }

    private var totalBeats: Int {
        guard let exercise else { return 0 }
        return exercise.notes.count * exercise.repetitions
    }

    private func remainingBeatsTime() -> TimeInterval {
        Double(totalBeats - beatCount) * Self.interval(atBPM: bpm)
    }

    private func updateEndDate() {
        endDate = startDate.addingTimeInterval(Double(totalBeats) * Self.interval(atBPM: bpm))
    }

    private static func interval(atBPM bpm: Int) -> TimeInterval {
        60 / Double(max(bpm, 1))
    }
}
