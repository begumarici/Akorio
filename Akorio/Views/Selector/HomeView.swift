//
//  HomeView.swift
//  Akorio
//
//  Created by Begüm Arıcı on 26.07.2026.
//

import SwiftUI
import SwiftData

struct HomeView: View {
    let viewModel: AppViewModel

    @Query(sort: \SavedChordSet.createdAt, order: .reverse)
    private var savedSets: [SavedChordSet]

    @Query(sort: \PracticeSession.completedAt, order: .reverse)
    private var practiceSessions: [PracticeSession]

    @State private var isGoalSheetPresented = false

    private var practiceStatistics: PracticeStatistics {
        PracticeStatisticsCalculator.calculate(from: practiceSessions)
    }

    private var dailyProgress: DailyProgress {
        DailyProgressCalculator.calculate(
            from: practiceSessions,
            goalMinutes: viewModel.settings.dailyGoalMinutes
        )
    }

    private var dailyPlan: DailyPlan {
        DailyPlanner.plan(
            goalMinutes: viewModel.settings.dailyGoalMinutes,
            sessions: practiceSessions
        )
    }

    var body: some View {
        ZStack(alignment: .top) {
            heroImage
            scrollContent
        }
    }

    private var heroImage: some View {
        Image("HomeHeroGuitar")
            .resizable()
            .scaledToFill()
            .frame(maxWidth: .infinity)
            .frame(height: 230, alignment: .top)
            .clipped()
            .mask(
                LinearGradient(
                    colors: [.black, .black, .clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .ignoresSafeArea(edges: .top)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var scrollContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                greetingSection
                progressSection
                planSection
            }
            .padding(20)
            .akorioContentWidth()
        }
        // On-device iOS 26.x lets a fitting page rubber-band in every
        // direction; only bounce when the content actually overflows.
        .scrollBounceBehavior(.basedOnSize, axes: [.vertical, .horizontal])
        .akorioIntegralWidth()
    }

    // MARK: - Progress
    private var progressSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("GÜNLÜK HEDEF")
                    .sectionHeaderStyle()

                Spacer()

                Button("Geçmişi Gör") {
                    viewModel.router.goToPracticeHistory()
                }
                .font(.akorio(13, .semibold))
                .foregroundColor(AppColor.accentText)
            }

            Button {
                isGoalSheetPresented = true
            } label: {
                dailyGoalCard
            }
            .buttonStyle(AppPressableCardStyle())
            .accessibilityHint(Text("Günlük hedefi değiştir"))
        }
        .sheet(isPresented: $isGoalSheetPresented) {
            DailyGoalSheet(settings: viewModel.settings)
                .presentationDetents([.height(260)])
                .presentationDragIndicator(.visible)
        }
    }

    private var dailyGoalCard: some View {
        HStack(spacing: AppSpacing.md) {
            DailyGoalRing(progress: dailyProgress, diameter: 80, lineWidth: 8)

            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(dailyProgress.todaySeconds / 60)")
                        .font(.akorio(26, .bold))
                        .foregroundColor(AppColor.textPrimary)
                    Text("/ \(dailyProgress.goalMinutes) Dakika")
                        .font(.akorio(15, .semibold))
                        .foregroundColor(AppColor.textSecondary)
                }
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)

                if practiceStatistics.currentStreak > 0 {
                    streakPill
                }
            }

            Spacer(minLength: 0)

            Image(systemName: "pencil")
                .font(.akorio(15, .semibold))
                .foregroundColor(AppColor.textTertiary)
                .accessibilityHidden(true)
        }
        .appCard(padding: AppSpacing.md, radius: AppRadius.large)
    }

    private var streakPill: some View {
        HStack(spacing: 4) {
            Image(systemName: "flame.fill")
                .accessibilityHidden(true)
            Text("\(practiceStatistics.currentStreak) günlük seri")
        }
        .font(.akorio(12, .semibold))
        .foregroundColor(AppColor.accentText)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Capsule().fill(AppColor.accentSoft))
    }

    // MARK: - Daily plan
    private var planSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("BUGÜNKÜ PLANIN")
                .sectionHeaderStyle()

            DailyPlanCard(
                plan: dailyPlan,
                content: planContent,
                onSelect: openPlanItem,
                onBrowse: viewModel.router.showPracticeHub
            )
        }
    }

    private var nextRhythmSession: RhythmSessionPlan {
        RhythmSessionPlanner.plan(
            records: practiceSessions.compactMap(\.rhythmRecord),
            chords: viewModel.settings.rhythmSessionChords
        )
    }

    private var planContent: DailyPlanContent {
        let exercise = FingerExerciseCatalog.todaysWarmUp(after: practiceSessions)
        let chords = ChordPlanner.dailyChords(after: practiceSessions)
        let rhythm = nextRhythmSession

        return DailyPlanContent(
            fingerExercise: exercise,
            chordLabels: chords,
            rhythmPattern: rhythm.focus,
            reasons: [
                .finger: .finger(exercise, sessions: practiceSessions),
                .chord: .chords(chords, sessions: practiceSessions),
                .rhythm: .rhythm(rhythm, records: practiceSessions.compactMap(\.rhythmRecord))
            ]
        )
    }

    /// Starts the exercise right away; a finished one is played again.
    private func openPlanItem(_ item: DailyPlanItem) {
        guard !item.isDone else {
            repeatPlanItem(item)
            return
        }

        switch item.kind {
        case .finger:
            let exercise = FingerExerciseCatalog.todaysWarmUp(after: practiceSessions)
            viewModel.router.goToFingerSession(FingerSessionPlan(
                exercise: exercise,
                startBPM: exercise.startingBPM(from: practiceSessions)
            ))
        case .chord:
            viewModel.startPlannedChordPractice(
                minutes: item.remainingMinutes,
                chordLabels: ChordPlanner.dailyChords(after: practiceSessions)
            )
        case .rhythm:
            viewModel.router.goToRhythmSession(nextRhythmSession)
        }
    }

    /// Plays the latest finished session of this kind again, instead of moving on to the next one.
    private func repeatPlanItem(_ item: DailyPlanItem) {
        switch item.kind {
        case .finger:
            guard let exercise = practiceSessions.lazy.compactMap(\.fingerExerciseID).first.flatMap(FingerExerciseCatalog.exercise(id:)) else { return }
            viewModel.router.goToFingerSession(FingerSessionPlan(
                exercise: exercise,
                startBPM: exercise.startingBPM(from: practiceSessions)
            ))
        case .chord:
            guard let last = practiceSessions.first(where: { $0.kind == .chord }) else { return }
            viewModel.startPlannedChordPractice(minutes: item.minutes, chordLabels: last.chordLabels)
        case .rhythm:
            let records = practiceSessions.compactMap(\.rhythmRecord)
            // Records hold the tempo the next session starts from, so without the latest one the plan starts as that session did.
            guard let last = records.first,
                  let pattern = RhythmCatalog.patterns.first(where: { $0.id == last.patternID }) else { return }
            viewModel.router.goToRhythmSession(RhythmSessionPlanner.plan(
                focus: pattern,
                records: Array(records.dropFirst()),
                chords: viewModel.settings.rhythmSessionChords
            ))
        }
    }

    // MARK: - Header
    private var header: some View {
        HStack(spacing: 12) {
            Text("Akorio")
                .font(.akorio(30, .bold))
                .foregroundColor(AppColor.textPrimary)

            Spacer()

            Button {
                viewModel.router.goToSaved()
            } label: {
                Image(systemName: "music.note.list")
            }
            .buttonStyle(AppIconButtonStyle())
            .accessibilityLabel("Kayıtlı Setler")
            .overlay(alignment: .topTrailing) {
                if !savedSets.isEmpty {
                    Text("\(savedSets.count)")
                        .font(.akorio(10, .bold))
                        .foregroundColor(AppColor.textOnAccent)
                        .padding(5)
                        .background(Circle().fill(AppColor.accent))
                        .offset(x: 6, y: -6)
                }
            }

            Button {
                viewModel.router.goToSettings()
            } label: {
                Image(systemName: "gearshape")
            }
            .buttonStyle(AppIconButtonStyle())
            .accessibilityLabel("Ayarlar")
        }
        .zIndex(1)
    }

    // MARK: - Greeting
    private var greetingSection: some View {
        HStack(alignment: .top, spacing: AppSpacing.xs) {
            Capsule()
                .fill(AppColor.accent)
                .frame(width: 4)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text("Merhaba!")
                    .font(.akorio(AppTypography.Size.title, .bold))
                    .foregroundColor(AppColor.textPrimary)
                Text("Düzenli pratik yap, gelişimini gör.")
                    .font(.akorio(AppTypography.Size.body, .medium))
                    .foregroundColor(AppColor.textSecondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        // Keep the text on the light half of the photo.
        .frame(maxWidth: 260, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview {
    let viewModel = AppViewModel()
    viewModel.lastPracticeChordLabels = ["Am", "Em", "G"]

    return ZStack {
        AppBackground()
        HomeView(viewModel: viewModel)
    }
    .modelContainer(for: [SavedChordSet.self, AppSettings.self, PracticeSession.self], inMemory: true)
}
