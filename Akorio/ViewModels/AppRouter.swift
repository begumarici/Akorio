//
//  AppRouter.swift
//  Akorio
//

import Foundation
import Observation

enum AppScreen: Hashable {
    case saved
    case practiceHistory
    case settings
    case levelDetail(ChordLevel)
    case practicePlan
    case tuner
    case metronome
    case rhythmExercises
    case rhythmExplore(favoritesOnly: Bool)
    case rhythmDetail(id: String)
    case rhythmPlayer(patternID: String?)
    case fingerExercises
}

enum AppTab: Hashable {
    case home
    case library
    case tools
}

/// Which tab is selected and which screens are pushed on the Home and Tools stacks.
@Observable
final class AppRouter {
    var selectedTab: AppTab = .home

    /// Bound directly to a `NavigationStack(path:)`, so pop (including the
    /// edge-swipe-back gesture) is handled natively.
    ///
    /// The "returned home" callback fires from here (not from a navigation
    /// function) because the native swipe-back gesture mutates `path`
    /// directly — it never calls our methods, so any cleanup has to react
    /// to `path` itself, not to how it changed.
    var path: [AppScreen] = [] {
        didSet {
            if path.isEmpty && !oldValue.isEmpty {
                onReturnedHome?()
            }
        }
    }

    /// The Tools tab's own stack (tuner, metronome).
    var toolsPath: [AppScreen] = []

    /// Shown full screen above the tabs, like the practice flow.
    var rhythmSession: RhythmSessionPlan?
    var fingerSession: FingerExercise?

    @ObservationIgnored var onReturnedHome: (() -> Void)?

    func goToSettings() { path.append(.settings) }
    func goToSaved() { path.append(.saved) }
    func goToPracticeHistory() { path.append(.practiceHistory) }
    func goToLevelDetail(_ level: ChordLevel) { path.append(.levelDetail(level)) }
    func goToPracticePlan() { path.append(.practicePlan) }
    func goToRhythmExercises() { path.append(.rhythmExercises) }
    func goToRhythmExplore(favoritesOnly: Bool = false) { path.append(.rhythmExplore(favoritesOnly: favoritesOnly)) }
    func goToRhythmDetail(id: String) { path.append(.rhythmDetail(id: id)) }
    func goToFingerExercises() { path.append(.fingerExercises) }
    func goToFingerSession(_ exercise: FingerExercise) { fingerSession = exercise }
    func closeFingerSession() { fingerSession = nil }
    func goToRhythmSession(_ plan: RhythmSessionPlan) { rhythmSession = plan }
    func closeRhythmSession() { rhythmSession = nil }

    /// Ends a session back on the rhythm hub, optionally with a pattern's prep screen on top.
    func returnToRhythmExercises(openingPatternID patternID: String? = nil) {
        rhythmSession = nil
        selectedTab = .home
        if let hub = path.lastIndex(of: .rhythmExercises) {
            path.removeSubrange(path.index(after: hub)...)
        } else {
            path = [.rhythmExercises]
        }
        if let patternID {
            path.append(.rhythmDetail(id: patternID))
        }
    }
    /// Opens in whichever tab asked, so back returns to where the user came from.
    func goToRhythmPlayer(patternID: String? = nil) {
        if selectedTab == .tools {
            toolsPath.append(.rhythmPlayer(patternID: patternID))
        } else {
            path.append(.rhythmPlayer(patternID: patternID))
        }
    }
    func goToTuner() { toolsPath.append(.tuner) }
    func goToMetronome() { toolsPath.append(.metronome) }

    /// Pops one screen — used by every back button. Mirrors the swipe-back
    /// gesture (one step at a time) instead of jumping straight to Home.
    func goBack() {
        if selectedTab == .tools {
            guard !toolsPath.isEmpty else { return }
            toolsPath.removeLast()
        } else {
            guard !path.isEmpty else { return }
            path.removeLast()
        }
    }

    func popPracticePlan() {
        if path.last == .practicePlan {
            path.removeLast()
        }
    }

    func goHome() {
        selectedTab = .home
        rhythmSession = nil
        fingerSession = nil
        path = []
        toolsPath = []
    }
}
