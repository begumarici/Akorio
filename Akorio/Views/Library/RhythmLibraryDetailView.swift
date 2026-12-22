//
//  RhythmLibraryDetailView.swift
//  Akorio
//

import SwiftUI

struct RhythmLibraryDetailView: View {
    let viewModel: AppViewModel
    let pattern: RhythmPattern

    @State private var playback = RhythmPlaybackEngine()
    @Environment(\.scenePhase) private var scenePhase

    private var settings: SettingsStore { viewModel.settings }
    private var isFavorite: Bool { settings.favoriteRhythmIDs.contains(pattern.id) }

    var body: some View {
        // The height lets the spacers centre the pattern while a short screen can still scroll.
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: AppSpacing.lg) {
                    header

                    Spacer(minLength: 0)

                    HStack(spacing: AppSpacing.xs) {
                        chip(pattern.level.title)
                        chip(pattern.meter.label)
                        chip("\(pattern.suggestedBPM) BPM")
                    }
                    .frame(maxWidth: .infinity)

                    RhythmStepGrid(pattern: pattern, activeStepIndex: playback.activeStepIndex)

                    Button {
                        playback.toggle(pattern, bpm: pattern.suggestedBPM)
                    } label: {
                        Label(
                            playback.isPlaying ? "Durdur" : "Dinle",
                            systemImage: playback.isPlaying ? "stop.fill" : "speaker.wave.2.fill"
                        )
                    }
                    .buttonStyle(AppPrimaryButtonStyle())

                    Spacer(minLength: 0)

                    legend
                }
                .padding(AppSpacing.screenMargin)
                .akorioContentWidth()
                .frame(minHeight: proxy.size.height)
            }
        }
        .scrollBounceBehavior(.basedOnSize, axes: [.vertical, .horizontal])
        .akorioIntegralWidth()
        .onDisappear { playback.stop() }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { playback.stop() }
        }
    }

    private func chip(_ text: String) -> some View {
        Text(verbatim: text)
            .font(.akorio(13, .semibold))
            .foregroundColor(AppColor.accentText)
            .padding(.horizontal, AppSpacing.sm)
            .padding(.vertical, 6)
            .background(Capsule().fill(AppColor.accentSoft))
    }

    /// Only the signs this pattern actually uses.
    private var legend: some View {
        let strokes = Set(pattern.steps.map(\.stroke))

        return VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("Nasıl okunur?")
                .font(.akorio(16, .semibold))
                .foregroundColor(AppColor.textPrimary)

            if strokes.contains(.down) { legendRow("arrow.down", "Aşağı vuruş") }
            if strokes.contains(.up) { legendRow("arrow.up", "Yukarı vuruş") }
            if strokes.contains(.mutedDown) { legendRow("xmark", "Susturulmuş vuruş") }
            if strokes.contains(.rest) { legendRow("arrow.up.and.down", "Soluk ok: elini salla, tellere dokunma") }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard(padding: AppSpacing.md)
    }

    private func legendRow(_ icon: String, _ text: LocalizedStringKey) -> some View {
        HStack(spacing: AppSpacing.sm) {
            Image(systemName: icon)
                .font(.akorio(15, .bold))
                .foregroundColor(AppColor.accent)
                .frame(width: 24)
                .accessibilityHidden(true)
            Text(text)
                .font(.akorio(14))
                .foregroundColor(AppColor.textSecondary)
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
                Image(systemName: isFavorite ? "heart.fill" : "heart")
                    .foregroundColor(isFavorite ? AppColor.accent : AppColor.textSecondary)
            }
            .buttonStyle(AppIconButtonStyle())
            .accessibilityLabel(isFavorite ? Text("Favorilerden çıkar") : Text("Favorilere ekle"))
        }
    }
}

#Preview {
    ZStack {
        AppBackground()
        RhythmLibraryDetailView(viewModel: AppViewModel(), pattern: RhythmCatalog.patterns[6])
    }
}
