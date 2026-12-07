//
//  RhythmDetailView.swift
//  Akorio
//

import SwiftData
import SwiftUI

struct RhythmDetailView: View {
    let viewModel: AppViewModel
    let pattern: RhythmPattern

    @Query(PracticeSession.rhythmHistory) private var rhythmSessions: [PracticeSession]

    @State private var playback = RhythmPlaybackEngine()
    @State private var hasSeenTips = false
    @State private var isChordPickerPresented = false
    @Environment(AppDialogCenter.self) private var dialogs

    private var settings: SettingsStore { viewModel.settings }
    private var isFavorite: Bool { settings.favoriteRhythmIDs.contains(pattern.id) }
    private var plan: RhythmSessionPlan {
        RhythmSessionPlanner.plan(
            focus: pattern,
            records: rhythmSessions.compactMap(\.rhythmRecord),
            chords: settings.rhythmSessionChords
        )
    }

    var body: some View {
        let plan = plan

        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                    header
                    HStack(spacing: 6) {
                        RhythmLevelBadge(level: pattern.level)
                        RhythmTagChip(text: pattern.meter.label)
                        RhythmTagChip(text: pattern.style.title)
                    }
                }

                patternSection
                sessionSection(plan)
            }
            .padding(.horizontal, AppSpacing.screenMargin)
            .padding(.top, AppSpacing.sm)
            .padding(.bottom, AppSpacing.md)
            .akorioContentWidth()
        }
        .scrollBounceBehavior(.basedOnSize, axes: [.vertical, .horizontal])
        .akorioIntegralWidth()
        .safeAreaInset(edge: .bottom, spacing: 0) {
            actionBar(plan)
        }
        .sheet(isPresented: $isChordPickerPresented) {
            RhythmChordPickerSheet(chords: plan.chords) { settings.selectRhythmSessionChords($0) }
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .task {
            // Wait for the push animation so the popup doesn't appear over the previous screen.
            guard (try? await Task.sleep(for: .milliseconds(350))) != nil else { return }
            presentTips()
        }
        .onDisappear {
            playback.stop()
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            AppNavHeader(title: pattern.title) {
                viewModel.router.goBack()
            }

            Spacer(minLength: AppSpacing.xs)

            Button {
                AkorioHaptics.selection(enabled: settings.hapticEnabled)
                settings.toggleFavoriteRhythm(id: pattern.id)
            } label: {
                Image(systemName: isFavorite ? "bookmark.fill" : "bookmark")
                    .foregroundColor(isFavorite ? AppColor.accent : AppColor.textSecondary)
            }
            .buttonStyle(AppIconButtonStyle())
            .accessibilityLabel(isFavorite ? Text("Favorilerden çıkar") : Text("Favorilere ekle"))
        }
    }

    private var patternSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            HStack {
                RhythmSectionTitle(text: "Ritim kalıbı")
                Spacer()
                Button {
                    playback.toggle(pattern, bpm: pattern.suggestedBPM)
                } label: {
                    Label(
                        playback.isPlaying ? LocalizedStringKey("Durdur") : LocalizedStringKey("Dinle"),
                        systemImage: playback.isPlaying ? "stop.fill" : "speaker.wave.2.fill"
                    )
                }
                .buttonStyle(AppSecondaryButtonStyle())
            }

            RhythmStepGrid(pattern: pattern, activeStepIndex: playback.activeStepIndex)
        }
    }

    private func sessionSection(_ plan: RhythmSessionPlan) -> some View {
        let minutes = Int((Double(plan.totalSeconds) / 60).rounded())

        return VStack(alignment: .leading, spacing: AppSpacing.xs) {
            HStack {
                RhythmSectionTitle(text: "Bu seansta")
                Spacer()
                Label(String(format: String(localized: "~%lld dk"), minutes), systemImage: "clock")
                    .font(.akorio(13, .semibold))
                    .foregroundColor(AppColor.textSecondary)
            }

            VStack(spacing: 0) {
                ForEach(Array(plan.steps.enumerated()), id: \.offset) { index, step in
                    if index > 0 {
                        Rectangle()
                            .fill(AppColor.stroke)
                            .frame(height: 1)
                            .padding(.leading, 52)
                    }
                    stepRow(step)
                }
            }
            .appCard(padding: AppSpacing.sm)

            Text(String(format: String(localized: "Tempo %lld BPM'den başlar, her turdan sonra verdiğin cevaba göre ayarlanır."), plan.startBPM))
                .font(.akorio(13))
                .foregroundColor(AppColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, AppSpacing.xxs)
        }
    }

    @ViewBuilder
    private func stepRow(_ step: RhythmSessionStep) -> some View {
        if step.chords.isEmpty {
            stepRowContent(step)
        } else {
            Button {
                isChordPickerPresented = true
            } label: {
                stepRowContent(step)
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text("Akorları değiştir"))
        }
    }

    private func stepRowContent(_ step: RhythmSessionStep) -> some View {
        HStack(spacing: AppSpacing.sm) {
            Image(systemName: step.kind.icon)
                .font(.akorio(15, .semibold))
                .foregroundColor(AppColor.accent)
                .frame(width: 40, height: 40)
                .background(Circle().fill(AppColor.accentSoft))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(step.kind.title)
                    .font(.akorio(15, .semibold))
                    .foregroundColor(AppColor.textPrimary)

                if step.pattern.id != pattern.id {
                    Text(step.pattern.title)
                        .font(.akorio(12))
                        .foregroundColor(AppColor.textSecondary)
                }

                if !step.chords.isEmpty {
                    HStack(spacing: 4) {
                        Text(step.chords.joined(separator: " → "))
                            .font(.akorio(13, .bold))
                        Image(systemName: "pencil")
                            .font(.akorio(11, .bold))
                            .accessibilityHidden(true)
                    }
                    .foregroundColor(AppColor.accentText)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(AppColor.accentSoft))
                }
            }

            Spacer(minLength: AppSpacing.xs)

            Text(verbatim: String(format: "%d:%02d", step.durationSeconds / 60, step.durationSeconds % 60))
                .font(.akorio(13, .medium))
                .foregroundColor(AppColor.textSecondary)
                .monospacedDigit()
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func actionBar(_ plan: RhythmSessionPlan) -> some View {
        VStack(spacing: 2) {
            Button {
                playback.stop()
                viewModel.router.goToRhythmSession(plan)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "play.fill")
                    Text("Seansa Başla")
                }
            }
            .buttonStyle(AppPrimaryButtonStyle())

            Button {
                playback.stop()
                viewModel.router.goToRhythmPlayer(patternID: pattern.id)
            } label: {
                Text("Serbest çal")
                    .font(.akorio(14, .semibold))
                    .foregroundColor(AppColor.accentText)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, AppSpacing.screenMargin)
        .padding(.top, 10)
        .akorioContentWidth()
        .background(AppColor.background.opacity(0.96))
    }

    private func presentTips() {
        guard !hasSeenTips else { return }
        hasSeenTips = true

        dialogs.present(AppDialog(
            icon: "lightbulb",
            title: String(localized: "Nasıl çalışılır?"),
            bullets: [
                String(localized: "Sayarak çal: ızgaradaki sayıları sesli söyle."),
                String(localized: "Kolun hiç durmasın. Soluk oklarda teli çalmadan aşağı yukarı hareket ettir."),
                String(localized: "Önce telleri susturup sadece ritme odaklan, sonra bir akorla çal."),
                String(localized: "Temiz çalabildiğin bir tempoyla başla, rahatladıkça birkaç BPM artır."),
            ],
            actions: [AppDialogAction(title: String(localized: "Devam Et"))]
        ))
    }
}

#Preview {
    ZStack {
        AppBackground()
        RhythmDetailView(viewModel: AppViewModel(), pattern: RhythmCatalog.patterns[6])
    }
    .environment(AppDialogCenter())
    .modelContainer(for: [PracticeSession.self], inMemory: true)
}
