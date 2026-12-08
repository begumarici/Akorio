//
//  RhythmPatternPickerSheet.swift
//  Akorio
//

import SwiftUI

struct RhythmPatternPickerSheet: View {
    let selectedID: String
    let favoriteIDs: Set<String>
    let onSelect: (RhythmPattern) -> Void

    @Environment(\.dismiss) private var dismiss

    private var favorites: [RhythmPattern] {
        RhythmCatalog.patterns.filter { favoriteIDs.contains($0.id) }
    }

    var body: some View {
        ZStack {
            AppBackground()

            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: AppSpacing.lg) {
                        HStack {
                            Text("Ritim seç")
                                .font(.akorio(AppTypography.Size.title, .bold))
                                .foregroundColor(AppColor.textPrimary)
                                .accessibilityAddTraits(.isHeader)
                            Spacer()
                            Button("Bitti") { dismiss() }
                                .font(.akorio(AppTypography.Size.headline, .semibold))
                                .foregroundColor(AppColor.accentText)
                                .frame(minWidth: 44, minHeight: 44)
                        }

                        if !favorites.isEmpty {
                            section(title: String(localized: "Favoriler"), patterns: favorites, idPrefix: "favorite")
                        }

                        ForEach(RhythmLevel.allCases, id: \.self) { level in
                            section(title: level.title, patterns: RhythmCatalog.patterns.filter { $0.level == level }, idPrefix: "all")
                        }
                    }
                    .padding(AppSpacing.screenMargin)
                    .akorioContentWidth()
                }
                .scrollBounceBehavior(.basedOnSize, axes: [.vertical, .horizontal])
                .akorioIntegralWidth()
                .onAppear {
                    proxy.scrollTo("all-\(selectedID)", anchor: .center)
                }
            }
        }
    }

    private func section(title: String, patterns: [RhythmPattern], idPrefix: String) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            RhythmSectionTitle(verbatim: title)

            VStack(spacing: AppSpacing.xs) {
                ForEach(patterns) { pattern in
                    row(pattern)
                        .id("\(idPrefix)-\(pattern.id)")
                }
            }
        }
    }

    private func row(_ pattern: RhythmPattern) -> some View {
        let isSelected = pattern.id == selectedID

        return Button {
            onSelect(pattern)
            dismiss()
        } label: {
            HStack(spacing: AppSpacing.sm) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(pattern.title)
                        .font(.akorio(16, .semibold))
                        .foregroundColor(isSelected ? AppColor.accentText : AppColor.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Text(verbatim: pattern.meter.label)
                        .font(.akorio(13))
                        .foregroundColor(AppColor.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                RhythmNotationView(pattern: pattern)
                    .frame(width: 92, height: 40)

                Image(systemName: "checkmark")
                    .font(.akorio(14, .bold))
                    .foregroundColor(AppColor.accent)
                    .frame(width: 18)
                    .opacity(isSelected ? 1 : 0)
                    .accessibilityHidden(true)
            }
            .padding(.leading, AppSpacing.xs)
            .padding(AppSpacing.sm)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous)
                    .fill(isSelected ? AppColor.accentSoft : AppColor.surface)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
