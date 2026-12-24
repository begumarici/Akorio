//
//  ContentView.swift
//  Akorio
//
//  Created by Begüm Arıcı on 26.07.2026.
//

import SwiftUI
import SwiftData
import StoreKit

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.requestReview) private var requestReview
    @State private var viewModel = AppViewModel()
    @State private var dialogs = AppDialogCenter()

    var body: some View {
        @Bindable var router = viewModel.router
        return ZStack {
            TabView(selection: $router.selectedTab) {
                homeTab
                    .tabItem { Label("Ana Sayfa", systemImage: "house.fill") }
                    .tag(AppTab.home)

                practiceTab
                    .tabItem { Label("Pratik", systemImage: "play.circle.fill") }
                    .tag(AppTab.practice)

                libraryTab
                    .tabItem { Label("Kütüphane", systemImage: "books.vertical.fill") }
                    .tag(AppTab.library)

                toolsTab
                    .tabItem { Label("Araçlar", systemImage: "wrench.and.screwdriver.fill") }
                    .tag(AppTab.tools)

                profileTab
                    .tabItem { Label("Profil", systemImage: "person.fill") }
                    .tag(AppTab.profile)
            }
            .tint(AppColor.accent)
            .toolbarBackground(AppColor.surface, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)

            if viewModel.session.isPresented {
                PracticeFlowView(viewModel: viewModel)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background {
                        AppBackground()
                            .ignoresSafeArea()
                    }
                    .transition(.move(edge: .trailing))
                    .zIndex(1)
            }

            if let plan = viewModel.router.rhythmSession {
                RhythmSessionView(viewModel: viewModel, plan: plan)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background {
                        AppBackground()
                            .ignoresSafeArea()
                    }
                    .transition(.move(edge: .trailing))
                    .zIndex(1)
            }

            if let plan = viewModel.router.fingerSession {
                FingerSessionView(viewModel: viewModel, plan: plan)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background {
                        AppBackground()
                            .ignoresSafeArea()
                    }
                    .transition(.move(edge: .trailing))
                    .zIndex(1)
            }

            // Above everything, tab bar and practice flow included.
            AppDialogHost(center: dialogs)
                .zIndex(2)
        }
        .environment(dialogs)
        .animation(
            .easeInOut(duration: 0.28),
            value: viewModel.session.isPresented
        )
        .animation(.easeInOut(duration: 0.28), value: viewModel.router.rhythmSession)
        .animation(.easeInOut(duration: 0.28), value: viewModel.router.fingerSession)
        // Light only for now; dark mode returns once its palette is defined.
        .preferredColorScheme(.light)
        .onAppear {
            viewModel.configure(context: modelContext)
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase != .active {
                viewModel.session.metronome.stop()
            }
        }
        .onChange(of: viewModel.session.shouldRequestReview) { _, shouldRequestReview in
            guard shouldRequestReview else { return }

            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(800))
                guard viewModel.session.shouldRequestReview else { return }
                requestReview()
                viewModel.session.reviewRequestWasHandled()
            }
        }
    }

    private var homeTab: some View {
        @Bindable var router = viewModel.router
        return NavigationStack(path: $router.path) {
            ZStack {
                AppBackground()
                HomeView(viewModel: viewModel)
            }
            .toolbar(.hidden, for: .navigationBar)
            .enableSwipeBack()
            .navigationDestination(for: AppScreen.self) { screenView($0) }
        }
    }

    private var practiceTab: some View {
        @Bindable var router = viewModel.router
        return NavigationStack(path: $router.practicePath) {
            ZStack {
                AppBackground()
                PracticeHubView(viewModel: viewModel)
            }
            .toolbar(.hidden, for: .navigationBar)
            .enableSwipeBack()
            .navigationDestination(for: AppScreen.self) { screenView($0) }
        }
    }

    private var libraryTab: some View {
        @Bindable var router = viewModel.router
        return NavigationStack(path: $router.libraryPath) {
            ZStack {
                AppBackground()
                LibraryView(viewModel: viewModel)
            }
            .toolbar(.hidden, for: .navigationBar)
            .enableSwipeBack()
            .navigationDestination(for: AppScreen.self) { screenView($0) }
        }
    }

    private var toolsTab: some View {
        @Bindable var router = viewModel.router
        return NavigationStack(path: $router.toolsPath) {
            ZStack {
                AppBackground()
                ToolsView(viewModel: viewModel)
            }
            .toolbar(.hidden, for: .navigationBar)
            .enableSwipeBack()
            .navigationDestination(for: AppScreen.self) { screenView($0) }
        }
    }

    private var profileTab: some View {
        @Bindable var router = viewModel.router
        return NavigationStack(path: $router.profilePath) {
            ZStack {
                AppBackground()
                ProfileView(viewModel: viewModel)
            }
            .toolbar(.hidden, for: .navigationBar)
            .enableSwipeBack()
            .navigationDestination(for: AppScreen.self) { screenView($0) }
        }
    }

    /// Every pushed screen, shared by the stacks that can show it.
    private func screenView(_ screen: AppScreen) -> some View {
        ZStack {
            AppBackground()
            switch screen {
            case .saved:
                SavedSetsView(viewModel: viewModel)
            case .practiceHistory:
                PracticeHistoryView(viewModel: viewModel)
            case .settings:
                SettingsView(viewModel: viewModel)
            case .chordLevels:
                ChordLevelsView(viewModel: viewModel)
            case .levelDetail(let level):
                LevelDetailView(viewModel: viewModel, level: level)
            case .practicePlan:
                PracticePlanView(
                    viewModel: viewModel,
                    onBack: viewModel.cancelPracticePlan,
                    onStart: viewModel.startPracticeFromPlan
                )
            case .tuner:
                TunerView(viewModel: viewModel, onBack: { viewModel.router.goBack() })
            case .metronome:
                MetronomeView(viewModel: viewModel)
            case .rhythmExercises:
                RhythmExercisesView(viewModel: viewModel)
            case .rhythmExplore(let favoritesOnly):
                RhythmExploreView(viewModel: viewModel, favoritesOnly: favoritesOnly)
            case .rhythmDetail(let id):
                if let pattern = RhythmCatalog.pattern(id: id) {
                    RhythmDetailView(viewModel: viewModel, pattern: pattern)
                }
            case .rhythmPlayer(let patternID):
                RhythmPlayerView(viewModel: viewModel, patternID: patternID)
            case .fingerExercises:
                FingerExercisesView(viewModel: viewModel)
            case .chordLibrary:
                ChordLibraryView(viewModel: viewModel)
            case .rhythmLibrary:
                RhythmLibraryView(viewModel: viewModel)
            case .rhythmLibraryDetail(let id):
                if let pattern = RhythmCatalog.pattern(id: id) {
                    RhythmLibraryDetailView(viewModel: viewModel, pattern: pattern)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [SavedChordSet.self, AppSettings.self, PracticeSession.self], inMemory: true)
}
