//
//  ClickMetronome.swift
//  Akorio
//

import Foundation
import Observation
import UIKit

/// The standalone metronome from the Tools tab: a steady click at a chosen
/// tempo with an accented first beat. Separate from `MetronomeEngine`, which
/// drives chord practice (count-in, chord loop, goal timer).
@Observable
final class ClickMetronome {
    static let bpmRange = PracticeConfiguration.bpmRange
    static let beatsPerBarRange = 2...7

    /// Change through `setBPM(_:)`, which keeps it inside `bpmRange`. (No
    /// `didSet` clamp: reassigning inside an observer of an `@Observable`
    /// property re-enters the setter.)
    private(set) var bpm = 100
    var beatsPerBar = 4
    var sound: MetronomeSound = .click
    var hapticEnabled = false

    private(set) var isPlaying = false
    /// The beat that just sounded (0-based), or -1 while stopped.
    private(set) var currentBeat = -1

    // Read every frame by the pendulum, so kept out of observation: they
    // change on each tick and nothing else needs to re-render for them.
    /// Number of clicks since start (1 on the first click).
    @ObservationIgnored private(set) var tickCount = 0
    @ObservationIgnored private(set) var lastTickDate = Date.distantPast
    /// Seconds from the last click to the next one.
    @ObservationIgnored private(set) var tickInterval: TimeInterval = 0.6

    // Created on the first start: building it starts the audio session, which
    // should not happen just because the screen was opened.
    @ObservationIgnored private var tone: ToneEngine?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private let haptic = UIImpactFeedbackGenerator(style: .rigid)

    func setBPM(_ value: Int) {
        bpm = value.clamped(to: Self.bpmRange)
    }

    /// Classical tempo marking for the current BPM.
    var tempoName: String {
        switch bpm {
        case ..<60: "Largo"
        case ..<76: "Adagio"
        case ..<108: "Andante"
        case ..<120: "Moderato"
        case ..<156: "Allegro"
        case ..<176: "Vivace"
        default: "Presto"
        }
    }

    func toggle() {
        isPlaying ? stop() : start()
    }

    func start() {
        guard !isPlaying else { return }
        if tone == nil { tone = ToneEngine() }
        isPlaying = true
        currentBeat = -1
        tickCount = 0
        tick()
        schedule()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        isPlaying = false
        currentBeat = -1
    }

    private var beatInterval: TimeInterval { 60.0 / Double(bpm) }

    private func tick() {
        let next = currentBeat + 1
        currentBeat = next >= beatsPerBar ? 0 : next
        let accent = currentBeat == 0

        if hapticEnabled {
            haptic.impactOccurred(intensity: accent ? 1.0 : 0.5)
        }
        tone?.play(sound, accent: accent)

        // A tempo change takes effect on the next beat instead of restarting.
        if let timer, abs(timer.timeInterval - beatInterval) > 0.0001 {
            schedule()
        }

        tickCount += 1
        lastTickDate = Date()
        tickInterval = beatInterval
    }

    private func schedule() {
        timer?.invalidate()
        let newTimer = Timer(timeInterval: beatInterval, repeats: true) { [weak self] _ in
            self?.tick()
        }
        timer = newTimer
        // Keep ticking while a wheel or scroll view is being dragged.
        RunLoop.main.add(newTimer, forMode: .common)
    }
}
