//
//  PracticePlanView.swift
//  Akorio
//

import SwiftUI

struct PracticePlanView: View {
    @Bindable var viewModel: AppViewModel
    let onBack: () -> Void
    let onStart: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                selectedChords
                tempoControls
                PracticePlanControls(viewModel: viewModel, showsExplanations: false, usesAppTheme: true)
            }
            .padding(20)
            .akorioContentWidth()
        }
        .scrollBounceBehavior(.basedOnSize, axes: [.vertical, .horizontal])
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .safeAreaInset(edge: .bottom) {
            Button("Pratiğe Başla", action: onStart)
                .buttonStyle(AppPrimaryButtonStyle())
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 8)
                .akorioContentWidth()
                .background(AppColor.background.opacity(0.96))
        }
    }

    private var header: some View {
        AppNavHeader(title: String(localized: "Pratik planı"), onBack: onBack)
    }

    private var selectedChords: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                sectionTitle("SEÇİLEN AKORLAR")

                Text(selectedChordSummary)
                    .font(.akorio(16, .semibold))
                    .foregroundColor(AppColor.textPrimary)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            Text(String(format: String(localized: "%@ akor"), "\(viewModel.chords.count)"))
                .font(.akorio(12, .semibold))
                .foregroundColor(AppColor.accentText)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Capsule().fill(AppColor.accentSoft))
        }
        .appCard(padding: AppSpacing.sm, radius: AppRadius.medium)
    }

    private var tempoControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("Tempo")

            VStack(spacing: 0) {
                PracticePlanWheelRow(
                    title: String(localized: "BPM"),
                    value: viewModel.practice.bpm,
                    range: PracticeConfiguration.bpmRange,
                    hapticEnabled: viewModel.settings.hapticEnabled,
                    onChange: { newValue in viewModel.updatePractice { $0.bpm = newValue } }
                )

                Rectangle()
                    .fill(AppColor.stroke)
                    .frame(height: 1)

                PracticePlanWheelRow(
                    title: String(localized: "Vuruş/Akor"),
                    value: viewModel.practice.beatsPerChord,
                    range: PracticeConfiguration.beatsPerChordRange,
                    hapticEnabled: viewModel.settings.hapticEnabled,
                    onChange: { newValue in viewModel.updatePractice { $0.beatsPerChord = newValue } }
                )
            }
            .appCard(padding: 0, radius: AppRadius.medium)
        }
    }

    private var selectedChordSummary: String {
        let visibleChords = viewModel.chords.prefix(4).map(\.label)
        let remainingCount = viewModel.chords.count - visibleChords.count
        let summary = visibleChords.joined(separator: ", ")

        guard remainingCount > 0 else { return summary }
        return "\(summary) +\(remainingCount)"
    }

    private func sectionTitle(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .textCase(.uppercase)
            .font(.akorio(11, .bold))
            .tracking(0.6)
            .foregroundColor(AppColor.textSecondary)
    }
}

/// A labelled value picked with a horizontal wheel. BPM and beats per chord
/// share this, so the two rows line up.
private struct PracticePlanWheelRow: View {
    let title: String
    let value: Int
    let range: ClosedRange<Int>
    let hapticEnabled: Bool
    let onChange: (Int) -> Void

    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            Text(title)
                .font(.akorio(14, .medium))
                .foregroundColor(AppColor.textPrimary)

            Spacer(minLength: 0)

            AppWheelPicker(
                value: value,
                range: range,
                title: title,
                hapticEnabled: hapticEnabled,
                onChange: onChange
            )
            .frame(maxWidth: 230)
        }
        .padding(.horizontal, AppSpacing.sm)
        .frame(minHeight: 64)
    }
}

#Preview {
    let viewModel = AppViewModel()
    viewModel.chords = ["Am", "Em", "G"].map(ChordItem.init(label:))

    return ZStack {
        AppBackground()
        PracticePlanView(viewModel: viewModel, onBack: {}, onStart: {})
    }
}
