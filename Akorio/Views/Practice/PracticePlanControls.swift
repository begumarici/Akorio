//
//  PracticePlanControls.swift
//  Akorio
//

import SwiftUI

struct PracticePlanControls: View {
    @Bindable var viewModel: AppViewModel
    var showsExplanations = true
    /// Uses the v2 light theme. Off until the practice screen itself moves
    /// over, since it still shows these controls on the old dark theme.
    var usesAppTheme = false

    private var primaryColor: Color { usesAppTheme ? AppColor.textPrimary : .akorioText }
    private var secondaryColor: Color { usesAppTheme ? AppColor.textSecondary : .akorioNeutral500 }
    private var rowColor: Color { usesAppTheme ? AppColor.surface : .akorioSurface }
    private var cornerRadius: CGFloat { usesAppTheme ? AppRadius.medium : AkorioRadius.md }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                sectionTitle("Hedef süre")

                Spacer()

                Text(viewModel.practice.durationGoal.title)
                    .font(.akorio(12, .medium))
                    .foregroundColor(secondaryColor)
            }

            HStack(spacing: 6) {
                ForEach(PracticeDurationGoal.allCases) { goal in
                    PracticeSettingOptionButton(
                        title: compactTitle(for: goal),
                        accessibilityLabel: goal.title,
                        isSelected: viewModel.practice.durationGoal == goal,
                        usesAppTheme: usesAppTheme
                    ) {
                        viewModel.updatePractice { $0.durationGoal = goal }
                    }
                }
            }

            if showsExplanations {
                Text("Süre dolduğunda pratik otomatik tamamlanır.")
                    .font(.akorio(11))
                    .foregroundColor(secondaryColor)
            }

            sectionTitle("Pratik seçenekleri")

            VStack(spacing: 1) {
                optionRow(
                    title: "Akor diyagramı göster",
                    isOn: viewModel.settings.showChordDiagram,
                    action: viewModel.settings.toggleShowChordDiagram
                )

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
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .overlay {
                if usesAppTheme {
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .stroke(AppColor.stroke, lineWidth: 1)
                }
            }
        }
    }

    private func sectionTitle(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .textCase(.uppercase)
            .font(.akorio(11, .bold))
            .tracking(0.6)
            .foregroundColor(secondaryColor)
    }

    private func compactTitle(for goal: PracticeDurationGoal) -> String {
        goal == .unlimited ? "∞" : "\(goal.rawValue)"
    }

    private func optionRow(
        title: LocalizedStringKey,
        isOn: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Group {
            if usesAppTheme {
                // The system switch: tappable across the row, and VoiceOver
                // reads the title with its on/off state.
                Toggle(isOn: Binding(get: { isOn }, set: { _ in action() })) {
                    Text(title)
                        .font(.akorio(14))
                        .foregroundColor(primaryColor)
                }
                .tint(AppColor.accent)
            } else {
                HStack {
                    Text(title)
                        .font(.akorio(14))
                        .foregroundColor(primaryColor)

                    Spacer()

                    AkorioToggle(isOn: isOn, onToggle: action)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, usesAppTheme ? 8 : 14)
        .background(rowColor)
    }
}

private struct PracticeSettingOptionButton: View {
    let title: String
    let accessibilityLabel: String
    let isSelected: Bool
    var usesAppTheme = false
    let action: () -> Void

    private var textColor: Color {
        if usesAppTheme { return isSelected ? AppColor.accentText : AppColor.textSecondary }
        return isSelected ? .akorioAccent100 : .akorioNeutral500
    }

    private var fillColor: Color {
        if usesAppTheme { return isSelected ? AppColor.accentSoft : AppColor.surface }
        return isSelected ? .akorioAccent900 : .akorioSurfaceHigh
    }

    private var strokeColor: Color {
        if usesAppTheme { return isSelected ? AppColor.accent : AppColor.stroke }
        return isSelected ? Color.akorioAccent500.opacity(0.55) : .akorioStroke
    }

    private var radius: CGFloat { usesAppTheme ? AppRadius.small : AkorioRadius.sm }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.akorio(12, .semibold))
                .foregroundColor(textColor)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity)
                .frame(minHeight: usesAppTheme ? 44 : 38)
                .background(
                    RoundedRectangle(cornerRadius: radius)
                        .fill(fillColor)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: radius)
                        .stroke(strokeColor, lineWidth: isSelected && usesAppTheme ? 2 : 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
