//
//  RhythmSessionController.swift
//  Akorio
//

import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class RhythmSessionController {
    enum Phase: Equatable {
        case ready
        case playing
        case paused
        case rating
        case finished
    }

    let plan: RhythmSessionPlan
    let playback = RhythmPlaybackEngine()

    private(set) var stepIndex = 0
    private(set) var phase: Phase = .ready
    private(set) var focusBPM: Int
    private(set) var stepElapsed: TimeInterval = 0
    private(set) var completedSeconds = 0
    private(set) var targetReached = false

    /// The last rating given at the current tempo.
    private var previousRating: RhythmRating?

    @ObservationIgnored private var context: ModelContext?
    @ObservationIgnored private var playStartDate: Date?
    @ObservationIgnored private var elapsedBeforePlay: TimeInterval = 0
    @ObservationIgnored private var ticker: Timer?

    init(plan: RhythmSessionPlan) {
        self.plan = plan
        focusBPM = plan.startBPM
    }

    func attach(_ context: ModelContext) {
        self.context = context
    }

    var step: RhythmSessionStep { plan.steps[min(stepIndex, plan.steps.count - 1)] }
    var currentBPM: Int { step.isFocus ? focusBPM : step.bpm }
    var remainingSeconds: Int { max(0, step.durationSeconds - Int(stepElapsed.rounded(.down))) }
    var stepProgress: Double { min(1, stepElapsed / Double(step.durationSeconds)) }
    var practicedSeconds: Int { completedSeconds + Int(stepElapsed) }
    /// A focus round at the suggested tempo; played to the end and not rated hard, it completes the pattern.
    var isTargetRound: Bool { step.isFocus && focusBPM >= plan.focus.suggestedBPM }
    var focusRoundNumber: Int? {
        guard case .focus(let round) = step.kind else { return nil }
        return round.rawValue + 1
    }

    // MARK: - Controls

    func start() {
        guard phase == .ready || phase == .paused else { return }
        phase = .playing
        playStartDate = Date()
        playback.start(step.pattern, bpm: currentBPM)
        let ticker = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        self.ticker = ticker
        RunLoop.main.add(ticker, forMode: .common)
    }

    func pause() {
        guard phase == .playing else { return }
        stopClock()
        phase = .paused
    }

    func togglePlayback() {
        phase == .playing ? pause() : start()
    }

    /// Ends the step early. The time played still counts, but a skipped round isn't rated, so it can't move the tempo or complete the pattern.
    func skip() {
        guard phase != .rating, phase != .finished else { return }
        previousRating = nil
        completeStep(skipped: true)
    }

    func rate(_ rating: RhythmRating) {
        guard phase == .rating else { return }
        if isTargetRound, rating != .hard { targetReached = true }
        let next = nextBPM(after: rating)
        previousRating = next == focusBPM ? rating : nil
        focusBPM = next
        advance()
    }

    func nextBPM(after rating: RhythmRating) -> Int {
        RhythmSessionPlanner.nextBPM(focusBPM, after: rating, previous: previousRating, for: plan.focus)
    }

    /// Leaving before the end saves nothing, so an unfinished session never counts towards the streak.
    func abandon() {
        stopClock()
    }

    // MARK: - Steps

    private func tick() {
        guard let playStartDate else { return }
        stepElapsed = elapsedBeforePlay + Date().timeIntervalSince(playStartDate)
        if stepElapsed >= Double(step.durationSeconds) {
            completeStep()
        }
    }

    private func completeStep(skipped: Bool = false) {
        stopClock()
        completedSeconds += min(Int(stepElapsed), step.durationSeconds)
        stepElapsed = 0
        elapsedBeforePlay = 0

        if step.isFocus && !skipped {
            phase = .rating
        } else {
            advance()
        }
    }

    private func advance() {
        if stepIndex + 1 < plan.steps.count {
            stepIndex += 1
            phase = .ready
        } else {
            phase = .finished
            record()
        }
    }

    private func stopClock() {
        ticker?.invalidate()
        ticker = nil
        playback.stop()
        if let playStartDate {
            elapsedBeforePlay += Date().timeIntervalSince(playStartDate)
            stepElapsed = elapsedBeforePlay
        }
        playStartDate = nil
    }

    private func record() {
        guard completedSeconds > 0, let context else { return }
        context.insert(PracticeSession(
            durationSeconds: completedSeconds,
            chordTransitionCount: 0,
            bpm: focusBPM,
            beatsPerChord: 0,
            chordLabels: [],
            rhythmPatternID: plan.focus.id,
            rhythmTargetReached: targetReached
        ))
        try? context.save()
    }
}
