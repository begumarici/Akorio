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
                header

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
        .appTip(.rhythmSession, settings: settings, dialogs: dialogs) { .rhythmSessionTips }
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
                dialogs.present(.rhythmSessionTips)
            } label: {
                Image(systemName: "info")
            }
            .buttonStyle(AppIconButtonStyle())
            .accessibilityLabel(Text("Seans nasıl işler?"))

            Button {
                AkorioHaptics.selection(enabled: settings.hapticEnabled)
                settings.toggleFavoriteRhythm(id: pattern.id)
            } label: {
                Image(systemName: isFavorite ? "heart.fill" : "heart")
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
                Text(verbatim: pattern.meter.label)
                    .font(.akorio(12, .bold))
                    .foregroundColor(AppColor.textTertiary)
                Spacer()
                RhythmListenButton(isPlaying: playback.isPlaying) {
                    playback.toggle(pattern, bpm: pattern.suggestedBPM)
                }
            }

            RhythmStepGrid(pattern: pattern, activeStepIndex: playback.activeStepIndex)
        }
    }

    private func sessionSection(_ plan: RhythmSessionPlan) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            HStack {
                RhythmSectionTitle(text: "Bu seansta")
                Spacer()
                Label(String(format: String(localized: "~%lld dk"), plan.totalMinutes), systemImage: "clock")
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

            Text(String(
                format: String(localized: "Tempo %lld BPM'den başlar, her turdan sonra zorlanmana bağlı olarak değişir. Hedef tempo %lld BPM: bu tempoda zorlanmadan çaldığında ritim tamamlanır."),
                plan.startBPM, pattern.suggestedBPM
            ))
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
        VStack(spacing: 1) {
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
                    .frame(maxWidth: .infinity, minHeight: 40)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, AppSpacing.screenMargin)
        .padding(.top, 10)
        .akorioContentWidth()
        .background {
            // The fade lets content visibly slide under the bar, so it's clear the page scrolls.
            VStack(spacing: 0) {
                LinearGradient(
                    colors: [AppColor.background.opacity(0), AppColor.background],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: Self.fadeHeight)
                AppColor.background
            }
            .padding(.top, -Self.fadeHeight)
            .ignoresSafeArea(edges: .bottom)
            .allowsHitTesting(false)
        }
    }

    private static let fadeHeight: CGFloat = 32
}

#Preview {
    ZStack {
        AppBackground()
        RhythmDetailView(viewModel: AppViewModel(), pattern: RhythmCatalog.patterns[6])
    }
    .environment(AppDialogCenter())
    .modelContainer(for: [PracticeSession.self], inMemory: true)
}
