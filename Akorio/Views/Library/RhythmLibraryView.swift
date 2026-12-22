//
//  RhythmLibraryView.swift
//  Akorio
//

import SwiftUI

/// The rhythm patterns as reference: nothing here plays or starts practice on its own.
struct RhythmLibraryView: View {
    let viewModel: AppViewModel

    /// Nil shows every style.
    @State private var style: RhythmStyle?

    private var settings: SettingsStore { viewModel.settings }

    var body: some View {
        let patterns = RhythmFilter(style: style).apply(to: RhythmCatalog.patterns, favorites: [])

        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                AppNavHeader(title: String(localized: "Ritimler")) {
                    viewModel.router.goBack()
                }
                .padding(.horizontal, AppSpacing.screenMargin)

                styleBar

                LazyVStack(alignment: .leading, spacing: AppSpacing.sm) {
                    ForEach(RhythmLevel.allCases, id: \.self) { level in
                        let inLevel = patterns.filter { $0.level == level }
                        if !inLevel.isEmpty {
                            Text(verbatim: level.title)
                                .font(.akorio(20, .bold))
                                .foregroundColor(AppColor.textPrimary)
                                .accessibilityAddTraits(.isHeader)
                                .padding(.top, AppSpacing.sm)

                            ForEach(inLevel) { card($0) }
                        }
                    }
                }
                .padding(.horizontal, AppSpacing.screenMargin)
            }
            .padding(.vertical, AppSpacing.screenMargin)
            .akorioContentWidth()
        }
        .scrollBounceBehavior(.basedOnSize, axes: [.vertical, .horizontal])
        .akorioIntegralWidth()
    }

    private var styleBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: AppSpacing.xs) {
                styleChip(nil)
                ForEach(RhythmStyle.allCases, id: \.self) { styleChip($0) }
            }
            .padding(.horizontal, AppSpacing.screenMargin)
        }
    }

    private func styleChip(_ option: RhythmStyle?) -> some View {
        let isSelected = style == option

        return Button {
            AkorioHaptics.selection(enabled: settings.hapticEnabled)
            style = option
        } label: {
            Text(option?.title ?? String(localized: "Tümü"))
                .font(.akorio(14, .semibold))
                .foregroundColor(isSelected ? AppColor.textOnAccent : AppColor.textSecondary)
                .padding(.horizontal, AppSpacing.md)
                .frame(minHeight: 36)
                .background(Capsule().fill(isSelected ? AnyShapeStyle(AppGradient.accent) : AnyShapeStyle(AppColor.surface)))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func card(_ pattern: RhythmPattern) -> some View {
        let isFavorite = settings.favoriteRhythmIDs.contains(pattern.id)

        return Button {
            viewModel.router.goToRhythmLibraryDetail(id: pattern.id)
        } label: {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                HStack(spacing: AppSpacing.xs) {
                    Text(pattern.title)
                        .font(.akorio(16, .semibold))
                        .foregroundColor(AppColor.textPrimary)

                    Text(verbatim: pattern.meter.label)
                        .font(.akorio(12, .bold))
                        .foregroundColor(AppColor.accentText)
                        .padding(.horizontal, AppSpacing.xs)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(AppColor.accentSoft))

                    Spacer(minLength: 0)

                    if isFavorite {
                        Image(systemName: "heart.fill")
                            .font(.akorio(14, .semibold))
                            .foregroundColor(AppColor.accent)
                            .accessibilityLabel(Text("Favori"))
                    }
                }

                RhythmNotationView(pattern: pattern)
                    .frame(height: 48)
                    .padding(AppSpacing.sm)
                    .background(
                        RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous)
                            .fill(AppColor.accentSoft)
                    )
            }
            .appCard(padding: AppSpacing.md)
        }
        .buttonStyle(AppPressableCardStyle())
        .accessibilityHint(Text("Ritmin ayrıntılarını açar"))
    }
}

#Preview {
    ZStack {
        AppBackground()
        RhythmLibraryView(viewModel: AppViewModel())
    }
}
