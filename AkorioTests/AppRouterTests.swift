import Testing
@testable import Akorio

@MainActor
struct AppRouterTests {
    @Test("Navigation helpers push screens in order")
    func pushesScreens() {
        let router = AppRouter()

        router.goToSettings()
        router.goToSaved()

        #expect(router.path == [.settings, .saved])
    }

    @Test("Ending a rhythm session returns to the hub and can open the next pattern")
    func returnToRhythmExercises() {
        let router = AppRouter()
        router.goToRhythmExercises()
        router.goToRhythmExplore()
        router.goToRhythmDetail(id: "basic-1")
        router.goToRhythmSession(RhythmSessionPlanner.plan(records: []))

        router.returnToRhythmExercises(openingPatternID: "basic-2")

        #expect(router.rhythmSession == nil)
        #expect(router.selectedTab == .practice)
        #expect(router.practicePath == [.rhythmExercises, .rhythmDetail(id: "basic-2")])

        router.returnToRhythmExercises()
        #expect(router.practicePath == [.rhythmExercises])
    }

    @Test("Going back pops one screen at a time")
    func goBackPopsOne() {
        let router = AppRouter()
        router.goToSettings()
        router.goToSaved()

        router.goBack()

        #expect(router.path == [.settings])
    }

    @Test("Only the practice plan screen is popped by popPracticePlan")
    func popsOnlyPracticePlan() {
        let router = AppRouter()
        router.goToChordLevels()

        router.popPracticePlan()
        #expect(router.practicePath == [.chordLevels])

        router.goToPracticePlan()
        router.popPracticePlan()
        #expect(router.practicePath == [.chordLevels])
    }

    @Test("showPractice opens the exercise on the Practice tab", arguments: [
        (PracticeKind.finger, AppScreen.fingerExercises),
        (.chord, .chordLevels),
        (.rhythm, .rhythmExercises),
    ])
    func showPractice(kind: PracticeKind, screen: AppScreen) {
        let router = AppRouter()
        router.goToRhythmExercises()
        router.goToRhythmExplore()

        router.showPractice(kind)

        #expect(router.selectedTab == .practice)
        #expect(router.practicePath == [screen])
    }

    @Test("Opening a level drops the previous chord selection")
    func openLevelStartsClean() {
        let viewModel = AppViewModel()
        viewModel.toggleChordLabel("Am")

        viewModel.openLevel(.expert)

        #expect(viewModel.chords.isEmpty)
        #expect(viewModel.router.practicePath == [.levelDetail(.expert)])
    }

    @Test("showPracticeHub opens the Practice tab at its root")
    func showPracticeHub() {
        let router = AppRouter()
        router.goToRhythmExercises()

        router.showPracticeHub()

        #expect(router.selectedTab == .practice)
        #expect(router.practicePath.isEmpty)
    }

    @Test("goHome selects the Home tab and clears the stack")
    func goHome() {
        let router = AppRouter()
        router.selectedTab = .tools
        router.goToTuner()
        router.goToSettings()
        router.goToFingerExercises()

        router.goHome()

        #expect(router.selectedTab == .home)
        #expect(router.path.isEmpty)
        #expect(router.practicePath.isEmpty)
        #expect(router.toolsPath.isEmpty)
    }

    @Test("Back on the Tools tab pops the tools stack")
    func backOnToolsTab() {
        let router = AppRouter()
        router.selectedTab = .tools
        router.goToTuner()
        router.goToMetronome()
        router.goToSettings()

        router.goBack()

        #expect(router.toolsPath == [.tuner])
        #expect(router.path == [.settings])
    }

    @Test("Back on the Practice tab pops the practice stack")
    func backOnPracticeTab() {
        let router = AppRouter()
        router.selectedTab = .practice
        router.goToRhythmExercises()
        router.goToRhythmExplore()
        router.goToSettings()

        router.goBack()

        #expect(router.practicePath == [.rhythmExercises])
        #expect(router.path == [.settings])
    }

    @Test("Saved sets opened from chord practice stay in the Practice tab")
    func savedSetsStayInPractice() {
        let router = AppRouter()
        router.selectedTab = .practice
        router.goToChordLevels()
        router.goToSaved()

        #expect(router.practicePath == [.chordLevels, .saved])
        #expect(router.path.isEmpty)
    }
}
