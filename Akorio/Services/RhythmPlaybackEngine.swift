//
//  RhythmPlaybackEngine.swift
//  Akorio
//

import Foundation
import Observation

/// Plays a rhythm pattern step by step. The highlighted step and the sound share
/// this one clock, so they cannot drift apart.
@Observable
final class RhythmPlaybackEngine {
    private(set) var isPlaying = false
    private(set) var activeStepIndex: Int?
    /// Bars completed since `start`, so chord changes can follow the bar line.
    private(set) var barIndex = 0
    private(set) var pattern: RhythmPattern?

    @ObservationIgnored private var bpm = 0
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var startDate = Date()
    @ObservationIgnored private var lastFireDate = Date()
    @ObservationIgnored private var stepCount = 0
    @ObservationIgnored private lazy var toneEngine = ToneEngine()

    func start(_ pattern: RhythmPattern, bpm: Int) {
        stop()
        self.pattern = pattern
        self.bpm = bpm
        isPlaying = true
        startDate = Date()
        stepCount = 0
        barIndex = 0
        fireStep()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        isPlaying = false
        activeStepIndex = nil
    }

    func toggle(_ pattern: RhythmPattern, bpm: Int) {
        if isPlaying && self.pattern?.id == pattern.id {
            stop()
        } else {
            start(pattern, bpm: bpm)
        }
    }

    /// Keeps the bar position: the next step lands one new-tempo step after the last one played.
    func changeTempo(to bpm: Int) {
        self.bpm = bpm
        guard let pattern, isPlaying else { return }

        let interval = pattern.stepInterval(atBPM: bpm)
        startDate = lastFireDate.addingTimeInterval(-Double(stepCount - 1) * interval)
        schedule(after: interval)
    }

    private func fireStep() {
        guard isPlaying, let pattern else { return }

        let index = stepCount % pattern.steps.count
        barIndex = stepCount / pattern.steps.count
        activeStepIndex = index
        play(pattern.steps[index])
        lastFireDate = startDate.addingTimeInterval(Double(stepCount) * pattern.stepInterval(atBPM: bpm))
        stepCount += 1
        schedule(after: pattern.stepInterval(atBPM: bpm))
    }

    // Scheduled from the start time rather than the last tick, so timer lateness never accumulates.
    private func schedule(after interval: TimeInterval) {
        timer?.invalidate()
        let fireDate = startDate.addingTimeInterval(Double(stepCount) * interval)
        let next = Timer(fire: fireDate, interval: 0, repeats: false) { [weak self] _ in
            self?.fireStep()
        }
        timer = next
        RunLoop.main.add(next, forMode: .common)
    }

    private func play(_ step: RhythmStep) {
        switch step.stroke {
        case .down: toneEngine.play(.wood, accent: step.isAccented)
        case .up: toneEngine.play(.click, accent: false)
        case .mutedDown: toneEngine.play(.beep, accent: false)
        case .rest: break
        }
    }
}
