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
        #expect(router.path == [.rhythmExercises, .rhythmDetail(id: "basic-2")])

        router.returnToRhythmExercises()
        #expect(router.path == [.rhythmExercises])
    }

    @Test("Going back pops one screen at a time")
    func goBackPopsOne() {
        let router = AppRouter()
        router.goToSettings()
        router.goToSaved()

        router.goBack()

        #expect(router.path == [.settings])
    }

    @Test("Returning to the root fires the callback, however the path changed")
    func returnedHomeCallback() {
        let router = AppRouter()
        var callCount = 0
        router.onReturnedHome = { callCount += 1 }

        router.goToSettings()
        router.path = []          // what the swipe-back gesture does
        router.goBack()           // already at root: nothing happens

        #expect(callCount == 1)
    }

    @Test("Moving between pushed screens does not fire the callback")
    func noCallbackWhileDeep() {
        let router = AppRouter()
        var callCount = 0
        router.onReturnedHome = { callCount += 1 }

        router.goToSettings()
        router.goToSaved()
        router.goBack()

        #expect(callCount == 0)
    }

    @Test("Only the practice plan screen is popped by popPracticePlan")
    func popsOnlyPracticePlan() {
        let router = AppRouter()
        router.goToSettings()

        router.popPracticePlan()
        #expect(router.path == [.settings])

        router.goToPracticePlan()
        router.popPracticePlan()
        #expect(router.path == [.settings])
    }

    @Test("goHome selects the Home tab and clears the stack")
    func goHome() {
        let router = AppRouter()
        router.selectedTab = .tools
        router.goToTuner()
        router.goToSettings()

        router.goHome()

        #expect(router.selectedTab == .home)
        #expect(router.path.isEmpty)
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
}
