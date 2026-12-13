//
//  PracticeHistoryView.swift
//  Akorio
//
//  Created by Begüm Arıcı on 03.10.2026.
//

import SwiftUI
import SwiftData

struct PracticeHistoryView: View {
    let viewModel: AppViewModel

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \PracticeSession.completedAt, order: .reverse)
    private var sessions: [PracticeSession]

    @Environment(AppDialogCenter.self) private var dialogs

    private var statistics: PracticeStatistics {
        PracticeStatisticsCalculator.calculate(from: sessions)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header

                if sessions.isEmpty {
                    emptyState
                } else {
                    overview
                    PracticeMonthCalendar(
                        sessions: sessions,
                        goalMinutes: viewModel.settings.dailyGoalMinutes
                    )
                    sessionList
                }
            }
            .padding(20)
            .akorioContentWidth()
        }
        .scrollBounceBehavior(.basedOnSize, axes: [.vertical, .horizontal])
        .akorioIntegralWidth()
    }

    // MARK: - Dialogs
    private func confirmDelete(_ session: PracticeSession) {
        dialogs.present(AppDialog(
            icon: "trash",
            tone: .danger,
            title: String(localized: "Bu pratik kaydı silinsin mi?"),
            actions: [
                AppDialogAction(title: String(localized: "Sil"), role: .destructive) { _ in
                    modelContext.delete(session)
                    try? modelContext.save()
                },
                AppDialogAction(title: String(localized: "Vazgeç"), role: .cancel),
            ]
        ))
    }

    private func confirmClearHistory() {
        dialogs.present(AppDialog(
            icon: "trash",
            tone: .danger,
            title: String(localized: "Tüm pratik geçmişi silinsin mi?"),
            message: String(localized: "Bu işlem geri alınamaz."),
            actions: [
                AppDialogAction(title: String(localized: "Tümünü Sil"), role: .destructive) { _ in
                    deleteAllSessions()
                },
                AppDialogAction(title: String(localized: "Vazgeç"), role: .cancel),
            ]
        ))
    }

    private var header: some View {
        AppNavHeader(title: String(localized: "Pratik Geçmişi")) {
            viewModel.router.goBack()
        }
    }

    private var overview: some View {
        AppStatStrip(stats: [
            AppStat(
                icon: "flame.fill",
                value: "\(statistics.currentStreak)",
                title: String(localized: "Günlük seri")
            ),
            AppStat(
                icon: "clock.fill",
                value: formattedTotalDuration,
                title: String(localized: "Toplam süre")
            ),
            AppStat(
                icon: "checkmark.circle.fill",
                value: "\(statistics.completedSessionCount)",
                title: String(localized: "Seans")
            ),
        ])
    }

    private var sessionList: some View {
        LazyVStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("TAMAMLANAN SEANSLAR")
                    .font(.akorio(11, .semibold))
                    .tracking(0.6)
                    .foregroundColor(AppColor.textSecondary)

                Spacer()

                Button("Tümünü Sil", role: .destructive) {
                    confirmClearHistory()
                }
                .font(.akorio(12, .semibold))
                .foregroundColor(AppColor.danger)
                .frame(minHeight: 44)
            }

            ForEach(sessions) { session in
                sessionRow(session)
            }
        }
    }

    private func sessionRow(_ session: PracticeSession) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text(sessionTitle(session))
                    .font(.akorio(16, .semibold))
                    .foregroundColor(AppColor.textPrimary)
                    .lineLimit(2)

                Text(sessionDetail(session))
                    .font(.akorio(12))
                    .foregroundColor(AppColor.textSecondary)

                if let targetMinutes = session.targetDurationMinutes {
                    Text(
                        session.goalCompleted
                            ? String(format: String(localized: "%lld dk hedef tamamlandı"), targetMinutes)
                            : String(format: String(localized: "Hedef: %lld dk"), targetMinutes)
                    )
                    .font(.akorio(11, .medium))
                    .foregroundColor(session.goalCompleted ? AppColor.accentText : AppColor.textSecondary)
                }

                Text(session.completedAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.akorio(11))
                    .foregroundColor(AppColor.textSecondary)
            }

            Spacer()

            Button {
                confirmDelete(session)
            } label: {
                Image(systemName: "trash")
                    .foregroundColor(AppColor.danger)
            }
            .buttonStyle(AppIconButtonStyle())
            .accessibilityLabel("Sil")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard(padding: AppSpacing.md, radius: AppRadius.medium)
    }

    private func sessionTitle(_ session: PracticeSession) -> String {
        if let id = session.fingerExerciseID {
            return FingerExerciseCatalog.exercise(id: id)?.title ?? String(localized: "Parmak Egzersizleri")
        }
        guard let id = session.rhythmPatternID else { return session.chordLabels.joined(separator: ", ") }
        return RhythmCatalog.pattern(id: id)?.title ?? String(localized: "Ritim Seansı")
    }

    private func sessionDetail(_ session: PracticeSession) -> String {
        if session.fingerExerciseID != nil {
            return String(
                format: String(localized: "Parmak · %@ · %lld BPM"),
                formattedDuration(session.durationSeconds),
                session.bpm
            )
        }
        if session.rhythmPatternID != nil {
            return String(
                format: String(localized: "Ritim · %@ · %lld BPM"),
                formattedDuration(session.durationSeconds),
                session.bpm
            )
        }
        return String(
            format: String(localized: "%@ · %lld geçiş · %lld BPM"),
            formattedDuration(session.durationSeconds),
            session.chordTransitionCount,
            session.bpm
        )
    }

    private func deleteAllSessions() {
        for session in sessions {
            modelContext.delete(session)
        }
        try? modelContext.save()
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "chart.bar.xaxis")
                .font(.akorio(34))
                .foregroundColor(AppColor.accent)
                .accessibilityHidden(true)

            Text("Tamamladığın pratik seansları burada görüntülenir.")
                .font(.akorio(AppTypography.Size.callout))
                .foregroundColor(AppColor.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }

    private var formattedTotalDuration: String {
        let totalMinutes = statistics.totalDurationSeconds / 60
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60

        if hours > 0 {
            return String(format: String(localized: "%lld sa %lld dk"), hours, minutes)
        }

        return String(format: String(localized: "%lld dk"), totalMinutes)
    }

    private func formattedDuration(_ seconds: Int) -> String {
        String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }
}

#Preview {
    ZStack {
        AppBackground()
        PracticeHistoryView(viewModel: AppViewModel())
    }
    .modelContainer(for: [SavedChordSet.self, AppSettings.self, PracticeSession.self], inMemory: true)
    .environment(AppDialogCenter())
}
