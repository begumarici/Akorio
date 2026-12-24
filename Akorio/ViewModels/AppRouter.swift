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
    case chordLevels
    case levelDetail(ChordLevel)
    case practicePlan
    case tuner
    case metronome
    case rhythmExercises
    case rhythmExplore(favoritesOnly: Bool)
    case rhythmDetail(id: String)
    case rhythmPlayer(patternID: String?)
    case fingerExercises
    case chordLibrary
    case rhythmLibrary
    case rhythmLibraryDetail(id: String)
}

enum AppTab: Hashable {
    case home
    case practice
    case library
    case tools
    case profile
}

/// Which tab is selected and which screens are pushed on each tab's stack.
@Observable
final class AppRouter {
    var selectedTab: AppTab = .home

    /// Bound directly to a `NavigationStack(path:)`, so pop (including the
    /// edge-swipe-back gesture) is handled natively.
    var path: [AppScreen] = []

    /// The Practice tab's own stack (finger, chord and rhythm exercises).
    var practicePath: [AppScreen] = []
    var libraryPath: [AppScreen] = []
    var profilePath: [AppScreen] = []

    /// The Tools tab's own stack (tuner, metronome).
    var toolsPath: [AppScreen] = []

    /// Shown full screen above the tabs, like the practice flow.
    var rhythmSession: RhythmSessionPlan?
    var fingerSession: FingerSessionPlan?

    func goToSettings() { pushHomeOrProfile(.settings) }
    func goToSaved() {
        if selectedTab == .practice {
            practicePath.append(.saved)
        } else {
            path.append(.saved)
        }
    }
    func goToPracticeHistory() { pushHomeOrProfile(.practiceHistory) }
    func goToChordLevels() { practicePath.append(.chordLevels) }
    func goToLevelDetail(_ level: ChordLevel) { practicePath.append(.levelDetail(level)) }
    func goToPracticePlan() { practicePath.append(.practicePlan) }
    func goToRhythmExercises() { practicePath.append(.rhythmExercises) }
    func goToRhythmExplore(favoritesOnly: Bool = false) { practicePath.append(.rhythmExplore(favoritesOnly: favoritesOnly)) }
    func goToRhythmDetail(id: String) { practicePath.append(.rhythmDetail(id: id)) }
    func goToFingerExercises() { practicePath.append(.fingerExercises) }
    func goToFingerSession(_ plan: FingerSessionPlan) { fingerSession = plan }
    /// A session started from the daily plan goes back to it when it ends.
    var sessionReturnsHome: Bool { selectedTab == .home }
    func closeFingerSession() { fingerSession = nil }
    func goToRhythmSession(_ plan: RhythmSessionPlan) { rhythmSession = plan }
    func closeRhythmSession() { rhythmSession = nil }

    /// Ends a session back on the rhythm hub, optionally with a pattern's prep screen on top.
    func returnToRhythmExercises(openingPatternID patternID: String? = nil) {
        rhythmSession = nil
        selectedTab = .practice
        if let hub = practicePath.lastIndex(of: .rhythmExercises) {
            practicePath.removeSubrange(practicePath.index(after: hub)...)
        } else {
            practicePath = [.rhythmExercises]
        }
        if let patternID {
            practicePath.append(.rhythmDetail(id: patternID))
        }
    }
    /// Opens in whichever tab asked, so back returns to where the user came from.
    func goToRhythmPlayer(patternID: String? = nil) {
        if selectedTab == .tools {
            toolsPath.append(.rhythmPlayer(patternID: patternID))
        } else {
            practicePath.append(.rhythmPlayer(patternID: patternID))
        }
    }

    func goToChordLibrary() { libraryPath.append(.chordLibrary) }
    func goToRhythmLibrary() { libraryPath.append(.rhythmLibrary) }
    func goToRhythmLibraryDetail(id: String) { libraryPath.append(.rhythmLibraryDetail(id: id)) }
    func goToTuner() { toolsPath.append(.tuner) }
    func goToMetronome() { toolsPath.append(.metronome) }

    /// Settings and history are reached from both Home and Profile.
    private func pushHomeOrProfile(_ screen: AppScreen) {
        if selectedTab == .profile {
            profilePath.append(screen)
        } else {
            path.append(screen)
        }
    }

    /// Pops one screen — used by every back button. Mirrors the swipe-back
    /// gesture (one step at a time) instead of jumping straight to Home.
    func goBack() {
        switch selectedTab {
        case .home:
            _ = path.popLast()
        case .practice:
            _ = practicePath.popLast()
        case .profile:
            _ = profilePath.popLast()
        case .library:
            _ = libraryPath.popLast()
        case .tools:
            _ = toolsPath.popLast()
        }
    }

    func popPracticePlan() {
        if practicePath.last == .practicePlan {
            practicePath.removeLast()
        }
    }

    /// Switches to the Practice tab with the given exercise's screen open.
    func showPractice(_ kind: PracticeKind) {
        selectedTab = .practice
        practicePath = switch kind {
        case .finger: [.fingerExercises]
        case .chord: [.chordLevels]
        case .rhythm: [.rhythmExercises]
        }
    }

    func showPracticeHub() {
        selectedTab = .practice
        practicePath = []
    }

    func goHome() {
        selectedTab = .home
        rhythmSession = nil
        fingerSession = nil
        path = []
        practicePath = []
        libraryPath = []
        profilePath = []
        toolsPath = []
    }
}
