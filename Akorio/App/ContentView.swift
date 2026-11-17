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

    var body: some View {
        @Bindable var router = viewModel.router
        return ZStack {
            TabView(selection: $router.selectedTab) {
                homeTab
                    .tabItem { Label("Ana Sayfa", systemImage: "house.fill") }
                    .tag(AppTab.home)

                libraryTab
                    .tabItem { Label("Kütüphane", systemImage: "books.vertical.fill") }
                    .tag(AppTab.library)

                tunerTab
                    .tabItem { Label("Akort Aleti", systemImage: "tuningfork") }
                    .tag(AppTab.tuner)
            }
            .tint(AppColor.accent)
            .toolbarBackground(AppColor.surface, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)

            if viewModel.session.isPresented {
                PracticeFlowView(viewModel: viewModel)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background {
                        AkorioBackground()
                            .ignoresSafeArea()
                    }
                    .transition(.move(edge: .trailing))
                    .zIndex(1)
            }
        }
        .animation(
            .easeInOut(duration: 0.28),
            value: viewModel.session.isPresented
        )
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
                SelectorView(viewModel: viewModel)
            }
            .toolbar(.hidden, for: .navigationBar)
            .enableSwipeBack()
            .navigationDestination(for: AppScreen.self) { screen in
                ZStack {
                    if screen.usesAppTheme {
                        AppBackground()
                    } else {
                        AkorioBackground()
                    }
                    switch screen {
                    case .saved:
                        SavedSetsView(viewModel: viewModel)
                    case .practiceHistory:
                        PracticeHistoryView(viewModel: viewModel)
                    case .settings:
                        SettingsView(viewModel: viewModel)
                    case .levelDetail(let level):
                        LevelDetailView(viewModel: viewModel, level: level)
                    case .practicePlan:
                        PracticePlanView(
                            viewModel: viewModel,
                            onBack: viewModel.cancelPracticePlan,
                            onStart: viewModel.startPracticeFromPlan
                        )
                    }
                }
                .toolbar(.hidden, for: .navigationBar)
            }
        }
    }

    private var libraryTab: some View {
        NavigationStack {
            ZStack {
                AkorioBackground()
                LibraryView()
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var tunerTab: some View {
        NavigationStack {
            ZStack {
                AkorioBackground()
                TunerView(viewModel: viewModel)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

private extension AppScreen {
    /// Screens already moved to the v2 theme. The rest keep the old dark
    /// background until they are migrated.
    var usesAppTheme: Bool {
        switch self {
        case .levelDetail, .practicePlan: true
        case .saved, .practiceHistory, .settings: false
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [SavedChordSet.self, AppSettings.self, PracticeSession.self], inMemory: true)
}
