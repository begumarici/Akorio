//
//  SelectorView.swift
//  Akorio
//
//  Created by Begüm Arıcı on 26.07.2026.
//

import SwiftUI
import SwiftData

struct SelectorView: View {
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
                if viewModel.hasLastPracticeSession {
                    continueSection
                }
                rhythmCard
                fingerCard
                levelSection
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
                Text("İLERLEME")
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
        HStack(spacing: AppSpacing.sm) {
            DailyGoalRing(progress: dailyProgress, diameter: 80, lineWidth: 8)

            HStack(alignment: .top, spacing: AppSpacing.sm) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 4) {
                        Text("GÜNLÜK HEDEF")
                            .tracking(0.6)
                        Image(systemName: "pencil")
                            .accessibilityHidden(true)
                    }
                    .font(.akorio(11, .semibold))
                    .foregroundColor(AppColor.textSecondary)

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
                .layoutPriority(1)

                Spacer(minLength: 0)

                Rectangle()
                    .fill(AppColor.stroke)
                    .frame(width: 1)
                    .frame(maxHeight: .infinity)

                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                    Text("TÜM ZAMANLAR")
                        .font(.akorio(11, .semibold))
                        .tracking(0.6)
                        .foregroundColor(AppColor.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    miniStat(value: formattedTotalDuration, title: String(localized: "Toplam süre"))
                    miniStat(value: "\(practiceStatistics.completedSessionCount)", title: String(localized: "Seans"))
                }
                .frame(width: 84, alignment: .leading)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .appCard(padding: AppSpacing.md, radius: AppRadius.large)
    }

    private func miniStat(value: String, title: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(value)
                .font(.akorio(16, .bold))
                .foregroundColor(AppColor.textPrimary)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(title)
                .font(.akorio(11))
                .foregroundColor(AppColor.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .accessibilityElement(children: .combine)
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

    private var formattedTotalDuration: String {
        let totalMinutes = practiceStatistics.totalDurationSeconds / 60
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60

        if hours > 0 {
            return String(format: String(localized: "%lld sa %lld dk"), hours, minutes)
        }

        return String(format: String(localized: "%lld dk"), totalMinutes)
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

    // MARK: - Continue last practice
    private var continueSection: some View {
        Button {
            viewModel.continueLastPractice()
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 6) {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.akorio(13, .semibold))
                    Text("KALDIĞIN YERDEN DEVAM ET")
                        .font(.akorio(11, .semibold))
                        .tracking(0.6)
                }
                .foregroundColor(AppColor.accentText)

                Text("Son Pratik Seansı")
                    .font(.akorio(20, .bold))
                    .foregroundColor(AppColor.textPrimary)

                Text(viewModel.lastPracticeSubtitle)
                    .font(.akorio(14))
                    .foregroundColor(AppColor.textSecondary)
                    .lineLimit(1)

                AppAccentPill(title: "Devam Et", systemImage: "play.fill")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .appCard(padding: AppSpacing.lg)
        }
        .buttonStyle(AppPressableCardStyle())
    }

    // MARK: - Exercises
    private var rhythmCard: some View {
        ExerciseEntryCard(
            icon: "music.note",
            title: "Ritim Egzersizleri",
            subtitle: "Farklı ritim kalıplarıyla çalımını geliştir.",
            action: viewModel.router.goToRhythmExercises
        )
    }

    private var fingerCard: some View {
        ExerciseEntryCard(
            icon: "hand.raised.fingers.spread",
            title: "Parmak Egzersizleri",
            subtitle: "Parmaklarını ısıt, el becerini geliştir.",
            action: viewModel.router.goToFingerExercises
        )
    }

    // MARK: - Level picker
    private var levelSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("SEVİYE SEÇ")
                .sectionHeaderStyle()

            VStack(spacing: 12) {
                ForEach(Array(ChordLevel.allCases.enumerated()), id: \.element) { index, level in
                    LevelRow(level: level, intensity: index) {
                        viewModel.router.goToLevelDetail(level)
                    }
                }
            }
        }
    }
}

// MARK: - Exercise entry card
private struct ExerciseEntryCard: View {
    let icon: String
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.akorio(22, .semibold))
                    .foregroundColor(AppColor.textOnAccent)
                    .frame(width: 56, height: 56)
                    .background(
                        RoundedRectangle(cornerRadius: AppRadius.medium)
                            .fill(AppGradient.accent)
                    )
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.akorio(16, .semibold))
                        .foregroundColor(AppColor.textPrimary)
                    Text(subtitle)
                        .font(.akorio(13))
                        .foregroundColor(AppColor.textSecondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "chevron.right")
                    .font(.akorio(14, .semibold))
                    .foregroundColor(AppColor.textTertiary)
                    .accessibilityHidden(true)
            }
            .appCard()
        }
        .buttonStyle(AppPressableCardStyle())
    }
}

// MARK: - Level row
private struct LevelRow: View {
    let level: ChordLevel
    /// 0 (easiest) ... 3 (hardest): the icon tile gets stronger with level.
    let intensity: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                iconTile

                // The akor count sits next to the title (not at the card's
                // edge) so the subtitle keeps the full text width. A narrow
                // column made one subtitle wrap to a third line and that card
                // taller than the others.
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(level.title)
                            .font(.akorio(16, .semibold))
                            .foregroundColor(AppColor.textPrimary)

                        Spacer(minLength: 4)

                        Text(String(format: String(localized: "%@ akor"), "\(level.chordLabels.count)"))
                            .font(.akorio(12, .semibold))
                            .foregroundColor(AppColor.accentText)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(AppColor.accentSoft))
                    }

                    Text(level.subtitle)
                        .font(.akorio(13))
                        .foregroundColor(AppColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Image(systemName: "chevron.right")
                    .font(.akorio(14, .semibold))
                    .foregroundColor(AppColor.textTertiary)
            }
            .appCard()
        }
        .buttonStyle(AppPressableCardStyle())
    }

    private var iconTile: some View {
        Image(systemName: level.icon)
            .font(.akorio(22, .semibold))
            .foregroundColor(AppColor.textOnAccent)
            .frame(width: 56, height: 56)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.medium)
                    .fill(tileStyle)
            )
    }

    private var tileStyle: AnyShapeStyle {
        switch intensity {
        case 0: AnyShapeStyle(AppGradient.accent.opacity(0.45))
        case 1: AnyShapeStyle(AppGradient.accent.opacity(0.75))
        case 2: AnyShapeStyle(AppGradient.accent)
        default: AnyShapeStyle(AppGradient.brown)
        }
    }
}

#Preview {
    let viewModel = AppViewModel()
    viewModel.lastPracticeChordLabels = ["Am", "Em", "G"]
    viewModel.lastPracticeBpm = 90

    return ZStack {
        AppBackground()
        SelectorView(viewModel: viewModel)
    }
    .modelContainer(for: [SavedChordSet.self, AppSettings.self, PracticeSession.self], inMemory: true)
}
