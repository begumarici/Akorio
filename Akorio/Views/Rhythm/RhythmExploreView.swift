//
//  RhythmExploreView.swift
//  Akorio
//

import SwiftUI

struct RhythmExploreView: View {
    let viewModel: AppViewModel
    @State private var filter: RhythmFilter
    @State private var playback = RhythmPlaybackEngine()
    @Environment(\.scenePhase) private var scenePhase

    init(viewModel: AppViewModel, favoritesOnly: Bool = false) {
        self.viewModel = viewModel
        _filter = State(initialValue: RhythmFilter(favoritesOnly: favoritesOnly))
    }

    private var settings: SettingsStore { viewModel.settings }

    private var patterns: [RhythmPattern] {
        filter.apply(to: RhythmCatalog.patterns, favorites: settings.favoriteRhythmIDs)
    }

    var body: some View {
        let patterns = patterns

        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                AppNavHeader(
                    title: filter.favoritesOnly
                        ? String(localized: "Favori Ritimlerim")
                        : String(localized: "Tüm Ritimleri Keşfet")
                ) {
                    viewModel.router.goBack()
                }

                Text("Farklı tarz ve zorluk seviyelerindeki ritimleri incele, dinle ve pratiğe başla.")
                    .font(.akorio(15))
                    .foregroundColor(AppColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                filterBar

                HStack {
                    Text("\(patterns.count) Ritim")
                        .font(.akorio(16, .semibold))
                        .foregroundColor(AppColor.textPrimary)
                        .contentTransition(.numericText())

                    Spacer()

                    sortMenu
                }
                .padding(.top, AppSpacing.xxs)

                if patterns.isEmpty {
                    emptyState
                } else {
                    LazyVStack(spacing: AppSpacing.sm) {
                        ForEach(patterns) { pattern in
                            RhythmPatternRow(
                                pattern: pattern,
                                activeStepIndex: playback.pattern?.id == pattern.id ? playback.activeStepIndex : nil,
                                isFavorite: settings.favoriteRhythmIDs.contains(pattern.id),
                                onPlay: { playback.toggle(pattern, bpm: pattern.suggestedBPM) },
                                onToggleFavorite: { toggleFavorite(pattern) },
                                onOpen: { viewModel.router.goToRhythmDetail(id: pattern.id) }
                            )
                        }
                    }
                }
            }
            .padding(AppSpacing.screenMargin)
            .akorioContentWidth()
        }
        .scrollBounceBehavior(.basedOnSize, axes: [.vertical, .horizontal])
        .akorioIntegralWidth()
        .akorioAnimation(.easeInOut(duration: 0.25), value: patterns.map(\.id))
        .onDisappear { playback.stop() }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { playback.stop() }
        }
    }

    private var filterBar: some View {
        HStack(spacing: AppSpacing.xs) {
            RhythmFilterMenu(icon: "cellularbars", title: "Zorluk", value: filter.level?.title) {
                Picker("Zorluk", selection: $filter.level) {
                    Text("Tümü").tag(RhythmLevel?.none)
                    ForEach(RhythmLevel.allCases, id: \.self) { Text($0.title).tag(Optional($0)) }
                }
            }

            RhythmFilterMenu(icon: "metronome", title: "Ölçü", value: filter.meter?.label) {
                Picker("Ölçü", selection: $filter.meter) {
                    Text("Tümü").tag(RhythmMeter?.none)
                    ForEach(RhythmMeter.allCases, id: \.self) { Text($0.label).tag(Optional($0)) }
                }
            }

            RhythmFilterMenu(icon: "guitars", title: "Tarz", value: filter.style?.title) {
                Picker("Tarz", selection: $filter.style) {
                    Text("Tümü").tag(RhythmStyle?.none)
                    ForEach(RhythmStyle.allCases, id: \.self) { Text($0.title).tag(Optional($0)) }
                }
            }
        }
    }

    private var sortMenu: some View {
        Menu {
            Picker("Sıralama", selection: $filter.sort) {
                ForEach(RhythmSort.allCases, id: \.self) { Text($0.title).tag($0) }
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "arrow.up.arrow.down")
                    .foregroundColor(AppColor.accent)
                Text("Sıralama:")
                    .foregroundColor(AppColor.textSecondary)
                Text(filter.sort.title)
                    .fontWeight(.semibold)
                    .foregroundColor(AppColor.textPrimary)
                Image(systemName: "chevron.down")
                    .font(.akorio(10, .bold))
                    .foregroundColor(AppColor.textSecondary)
            }
            .font(.akorio(13))
            .padding(.horizontal, AppSpacing.sm)
            .frame(minHeight: 36)
            .background(Capsule().fill(AppColor.surface))
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        VStack(spacing: AppSpacing.sm) {
            Image(systemName: filter.favoritesOnly && !filter.isFiltering ? "bookmark" : "line.3.horizontal.decrease")
                .font(.akorio(28, .semibold))
                .foregroundColor(AppColor.accent)

            if filter.favoritesOnly && !filter.isFiltering {
                Text("Henüz favori ritmin yok. Beğendiğin ritimleri yer imi simgesine dokunarak kaydet.")
            } else {
                Text("Bu filtrelere uyan ritim yok.")
                Button("Filtreleri temizle") {
                    filter.level = nil
                    filter.meter = nil
                    filter.style = nil
                }
                .font(.akorio(15, .semibold))
                .foregroundColor(AppColor.accentText)
                .frame(minHeight: 44)
            }
        }
        .font(.akorio(15))
        .foregroundColor(AppColor.textSecondary)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.xxl)
    }

    private func toggleFavorite(_ pattern: RhythmPattern) {
        AkorioHaptics.selection(enabled: settings.hapticEnabled)
        settings.toggleFavoriteRhythm(id: pattern.id)
    }
}

private struct RhythmFilterMenu<Content: View>: View {
    let icon: String
    let title: LocalizedStringKey
    let value: String?
    @ViewBuilder let content: Content

    var body: some View {
        Menu {
            content
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.akorio(15, .semibold))
                    .foregroundColor(value == nil ? AppColor.accent : AppColor.textOnAccent)

                VStack(alignment: .leading, spacing: 0) {
                    Text(title)
                        .font(.akorio(11))
                        .foregroundColor(value == nil ? AppColor.textSecondary : AppColor.textOnAccent.opacity(0.85))
                    Text(value ?? String(localized: "Tümü"))
                        .font(.akorio(14, .semibold))
                        .foregroundColor(value == nil ? AppColor.textPrimary : AppColor.textOnAccent)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.8)

                Spacer(minLength: 0)

                Image(systemName: "chevron.down")
                    .font(.akorio(10, .bold))
                    .foregroundColor(value == nil ? AppColor.textSecondary : AppColor.textOnAccent)
            }
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous)
                    .fill(value == nil ? AnyShapeStyle(AppColor.surface) : AnyShapeStyle(AppGradient.accent))
            )
        }
    }
}

struct RhythmPatternRow: View {
    let pattern: RhythmPattern
    let activeStepIndex: Int?
    let isFavorite: Bool
    let onPlay: () -> Void
    let onToggleFavorite: () -> Void
    let onOpen: () -> Void

    private var isPlaying: Bool { activeStepIndex != nil }

    var body: some View {
        HStack(spacing: AppSpacing.xs) {
            Button(action: onPlay) {
                Image(systemName: isPlaying ? "stop.fill" : "play.fill")
                    .font(.akorio(18, .bold))
                    .foregroundColor(AppColor.textOnAccent)
                    .frame(width: 44, height: 44)
                    .background(
                        RoundedRectangle(cornerRadius: AppRadius.small, style: .continuous)
                            .fill(AppGradient.accent)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isPlaying ? Text("Durdur") : Text("Dinle"))

            Button(action: onOpen) {
                HStack(spacing: AppSpacing.xs) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(pattern.title)
                            .font(.akorio(15, .bold))
                            .foregroundColor(AppColor.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)

                        HStack(spacing: 6) {
                            RhythmLevelBadge(level: pattern.level)
                            Text(pattern.meter.label)
                                .font(.akorio(12, .semibold))
                                .foregroundColor(AppColor.textSecondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(AppColor.track))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    RhythmNotationView(pattern: pattern, activeStepIndex: activeStepIndex)
                        .frame(width: 92, height: 44)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text("Ritmin ayrıntılarını açar"))

            Button(action: onToggleFavorite) {
                Image(systemName: isFavorite ? "bookmark.fill" : "bookmark")
                    .font(.akorio(18, .semibold))
                    .foregroundColor(isFavorite ? AppColor.accent : AppColor.textSecondary)
                    .frame(width: 28, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isFavorite ? Text("Favorilerden çıkar") : Text("Favorilere ekle"))
        }
        .appCard(padding: AppSpacing.sm)
    }
}

#Preview {
    ZStack {
        AppBackground()
        RhythmExploreView(viewModel: AppViewModel())
    }
}
