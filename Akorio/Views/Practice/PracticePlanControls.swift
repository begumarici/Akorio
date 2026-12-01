//
//  PracticePlanControls.swift
//  Akorio
//

import SwiftUI

struct PracticePlanControls: View {
    @Bindable var viewModel: AppViewModel
    var showsExplanations = true

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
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

            HStack {
                sectionTitle("Hedef süre")

                Spacer()

                Text(viewModel.practice.durationGoal.title)
                    .font(.akorio(12, .medium))
                    .foregroundColor(AppColor.textSecondary)
            }

            HStack(spacing: 6) {
                ForEach(PracticeDurationGoal.allCases) { goal in
                    PracticeSettingOptionButton(
                        title: compactTitle(for: goal),
                        accessibilityLabel: goal.title,
                        isSelected: viewModel.practice.durationGoal == goal
                    ) {
                        viewModel.updatePractice { $0.durationGoal = goal }
                    }
                }
            }

            if showsExplanations {
                Text("Süre dolduğunda pratik otomatik tamamlanır.")
                    .font(.akorio(11))
                    .foregroundColor(AppColor.textSecondary)
            }

            sectionTitle("Pratik seçenekleri")

            VStack(spacing: 1) {
                optionRow(
                    title: "Aynı akoru art arda getirme",
                    isOn: viewModel.practice.preventBackToBackRepeat,
                    action: { viewModel.updatePractice { $0.preventBackToBackRepeat.toggle() } }
                )

                optionRow(
                    title: "Başlangıç sayımı",
                    isOn: viewModel.practice.countInEnabled,
                    action: { viewModel.updatePractice { $0.countInEnabled.toggle() } }
                )

                optionRow(
                    title: "Metronom sesi",
                    isOn: viewModel.practice.metronomeSoundEnabled,
                    action: { viewModel.updatePractice { $0.metronomeSoundEnabled.toggle() } }
                )

                optionRow(
                    title: "Haptik geri bildirim",
                    isOn: viewModel.settings.hapticEnabled,
                    action: viewModel.settings.toggleHaptic
                )

                optionRow(
                    title: "Akorun ilk vuruşunu vurgula",
                    isOn: viewModel.practice.accentFirstBeat,
                    action: { viewModel.updatePractice { $0.accentFirstBeat.toggle() } }
                )
            }
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium))
            .background(
                RoundedRectangle(cornerRadius: AppRadius.medium)
                    .fill(AppColor.surface)
                    .shadow(color: AppColor.brown.opacity(0.10), radius: 14, y: 6)
            )
        }
    }

    private func sectionTitle(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .textCase(.uppercase)
            .font(.akorio(11, .bold))
            .tracking(0.6)
            .foregroundColor(AppColor.textSecondary)
    }

    private func compactTitle(for goal: PracticeDurationGoal) -> String {
        goal == .unlimited ? "∞" : "\(goal.rawValue)"
    }

    private func optionRow(
        title: LocalizedStringKey,
        isOn: Bool,
        action: @escaping () -> Void
    ) -> some View {
        // The system switch: tappable across the row, and VoiceOver reads
        // the title with its on/off state.
        Toggle(isOn: Binding(get: { isOn }, set: { _ in action() })) {
            Text(title)
                .font(.akorio(14))
                .foregroundColor(AppColor.textPrimary)
        }
        .tint(AppColor.accent)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(AppColor.surface)
    }
}

private struct PracticeSettingOptionButton: View {
    let title: String
    let accessibilityLabel: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.akorio(12, .semibold))
                .foregroundColor(isSelected ? AppColor.accentText : AppColor.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 44)
                .background(
                    RoundedRectangle(cornerRadius: AppRadius.small)
                        .fill(isSelected ? AppColor.accentSoft : AppColor.surface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.small)
                        .stroke(isSelected ? AppColor.accent : Color.clear, lineWidth: 2)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// A labelled value picked with a horizontal wheel. BPM and beats per chord
/// share this, so the two rows line up.
struct PracticePlanWheelRow: View {
    let title: String
    let value: Int
    let range: ClosedRange<Int>
    let hapticEnabled: Bool
    var itemWidth: CGFloat = 44
    var label: (Int) -> String = { "\($0)" }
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
                itemWidth: itemWidth,
                label: label,
                onChange: onChange
            )
            .frame(maxWidth: 230)
        }
        .padding(.horizontal, AppSpacing.sm)
        .frame(minHeight: 64)
    }
}
