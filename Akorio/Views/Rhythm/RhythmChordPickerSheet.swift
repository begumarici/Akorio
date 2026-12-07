//
//  RhythmChordPickerSheet.swift
//  Akorio
//

import SwiftUI

struct RhythmChordPickerSheet: View {
    private enum Slot: CaseIterable {
        case single
        case firstChange
        case secondChange

        var title: LocalizedStringKey {
            switch self {
            case .single: "Tek akor"
            case .firstChange: "Değişim 1"
            case .secondChange: "Değişim 2"
            }
        }
    }

    let onChange: (RhythmSessionChords) -> Void

    @State private var chords: RhythmSessionChords
    @State private var slot: Slot = .single
    @State private var expandedGroups: Set<String>
    @Environment(\.dismiss) private var dismiss

    init(chords: RhythmSessionChords, onChange: @escaping (RhythmSessionChords) -> Void) {
        self.onChange = onChange
        _chords = State(initialValue: chords)
        // Harder groups start folded unless a chosen chord is in them.
        let chosen = Set(chords.stored)
        let expanded = RhythmSessionChords.groups
            .filter { $0.isRecommended || !chosen.isDisjoint(with: $0.labels) }
            .map(\.title)
        _expandedGroups = State(initialValue: Set(expanded))
    }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: AppSpacing.xs), count: 4)

    var body: some View {
        ZStack {
            AppBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: AppSpacing.lg) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Akorlar")
                                .font(.akorio(AppTypography.Size.title, .bold))
                                .foregroundColor(AppColor.textPrimary)
                                .accessibilityAddTraits(.isHeader)
                            Spacer()
                            Button("Bitti") { dismiss() }
                                .font(.akorio(AppTypography.Size.headline, .semibold))
                                .foregroundColor(AppColor.accentText)
                                .frame(minWidth: 44, minHeight: 44)
                        }

                        Text("Ritme odaklanmak için kolay akorlar önerilir.")
                            .font(.akorio(14))
                            .foregroundColor(AppColor.textSecondary)
                    }

                    slotPicker

                    ForEach(RhythmSessionChords.groups, id: \.title) { group in
                        groupSection(group)
                    }
                }
                .padding(AppSpacing.screenMargin)
                .akorioContentWidth()
            }
            .scrollBounceBehavior(.basedOnSize, axes: [.vertical, .horizontal])
            .akorioIntegralWidth()
        }
        .onChange(of: chords) { _, newValue in
            onChange(newValue)
        }
    }

    private var slotPicker: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            RhythmSectionTitle(text: "Hangi tur için?")

            HStack(spacing: 4) {
                ForEach(Slot.allCases, id: \.self) { option in
                    let isSelected = option == slot
                    Button {
                        slot = option
                    } label: {
                        VStack(spacing: 2) {
                            Text(option.title)
                                .font(.akorio(12, .semibold))
                                .foregroundColor(isSelected ? AppColor.textPrimary : AppColor.textSecondary)
                            Text(chord(in: option))
                                .font(.akorio(17, .bold))
                                .foregroundColor(isSelected ? AppColor.accentText : AppColor.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                        }
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(
                            RoundedRectangle(cornerRadius: AppRadius.small, style: .continuous)
                                .fill(isSelected ? AppColor.surface : .clear)
                                .shadow(color: AppColor.brown.opacity(isSelected ? 0.1 : 0), radius: 6, y: 2)
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
            .padding(4)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous)
                    .fill(AppColor.track)
            )
            .akorioAnimation(.spring(response: 0.3, dampingFraction: 0.85), value: slot)
        }
    }

    private func groupSection(_ group: RhythmChordGroup) -> some View {
        let isExpanded = expandedGroups.contains(group.title)

        return VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Button {
                if isExpanded {
                    expandedGroups.remove(group.title)
                } else {
                    expandedGroups.insert(group.title)
                }
            } label: {
                HStack(spacing: 6) {
                    RhythmSectionTitle(verbatim: group.title)
                    if group.isRecommended {
                        Text("Önerilen")
                            .font(.akorio(11, .bold))
                            .foregroundColor(AppColor.accentText)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(AppColor.accentSoft))
                    }
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.akorio(12, .bold))
                        .foregroundColor(AppColor.textSecondary)
                        .rotationEffect(.degrees(isExpanded ? 0 : -90))
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 32)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(isExpanded ? Text("Açık") : Text("Kapalı"))

            if isExpanded {
                LazyVGrid(columns: columns, spacing: AppSpacing.xs) {
                    ForEach(group.labels, id: \.self) { label in
                        chordButton(label)
                    }
                }
            }
        }
    }

    private func chordButton(_ label: String) -> some View {
        let isSelected = label == chord(in: slot)
        let isDisabled = label == excludedChord

        return Button {
            select(label)
        } label: {
            Text(label)
                .font(.akorio(16, .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundColor(isSelected ? AppColor.textOnAccent : AppColor.textPrimary)
                .padding(.horizontal, 4)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(
                    RoundedRectangle(cornerRadius: AppRadius.small, style: .continuous)
                        .fill(isSelected ? AnyShapeStyle(AppGradient.accent) : AnyShapeStyle(AppColor.surface))
                )
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.35 : 1)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func chord(in slot: Slot) -> String {
        switch slot {
        case .single: chords.single
        case .firstChange: chords.change[0]
        case .secondChange: chords.change[1]
        }
    }

    private var excludedChord: String? {
        switch slot {
        case .single: nil
        case .firstChange: chords.change[1]
        case .secondChange: chords.change[0]
        }
    }

    private func select(_ label: String) {
        switch slot {
        case .single: chords.single = label
        case .firstChange: chords.change[0] = label
        case .secondChange: chords.change[1] = label
        }
    }
}
