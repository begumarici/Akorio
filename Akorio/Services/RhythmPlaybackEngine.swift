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
    private(set) var pattern: RhythmPattern?
    private(set) var bpm = 0

    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var startDate = Date()
    @ObservationIgnored private var stepCount = 0
    @ObservationIgnored private lazy var toneEngine = ToneEngine()

    func start(_ pattern: RhythmPattern, bpm: Int) {
        stop()
        self.pattern = pattern
        self.bpm = bpm
        isPlaying = true
        startDate = Date()
        stepCount = 0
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

    func changeTempo(to bpm: Int) {
        guard let pattern, isPlaying else {
            self.bpm = bpm
            return
        }
        start(pattern, bpm: bpm)
    }

    private func fireStep() {
        guard isPlaying, let pattern else { return }

        let index = stepCount % pattern.steps.count
        activeStepIndex = index
        play(pattern.steps[index])
        stepCount += 1

        // Scheduled from the start time rather than the last tick, so timer lateness never accumulates.
        let fireDate = startDate.addingTimeInterval(Double(stepCount) * pattern.stepInterval(atBPM: bpm))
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
