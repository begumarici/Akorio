//
//  DailyGoalSheet.swift
//  Akorio
//

import SwiftUI

struct DailyGoalSheet: View {
    let settings: SettingsStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            AppBackground()

            VStack(alignment: .leading, spacing: AppSpacing.md) {
                HStack {
                    Text("Günlük hedef")
                        .font(.akorio(AppTypography.Size.title, .bold))
                        .foregroundColor(AppColor.textPrimary)

                    Spacer()

                    Button("Bitti") { dismiss() }
                        .font(.akorio(AppTypography.Size.headline, .semibold))
                        .foregroundColor(AppColor.accentText)
                        .frame(minWidth: 44, minHeight: 44)
                }

                Text("Her gün kaç dakika pratik yapmak istersin?")
                    .font(.akorio(15))
                    .foregroundColor(AppColor.textSecondary)

                HStack(spacing: AppSpacing.xs) {
                    ForEach(DailyGoal.options, id: \.self) { minutes in
                        option(minutes)
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(AppSpacing.lg)
        }
    }

    private func option(_ minutes: Int) -> some View {
        let isSelected = settings.dailyGoalMinutes == minutes

        return Button {
            AkorioHaptics.selection(enabled: settings.hapticEnabled)
            settings.selectDailyGoal(minutes: minutes)
        } label: {
            VStack(spacing: 0) {
                Text("\(minutes)")
                    .font(.akorio(24, .bold))
                    .foregroundColor(isSelected ? AppColor.accentText : AppColor.textPrimary)
                    .monospacedDigit()
                Text("dk")
                    .font(.akorio(12, .medium))
                    .foregroundColor(isSelected ? AppColor.accentText : AppColor.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 72)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous)
                    .fill(isSelected ? AppColor.accentSoft : AppColor.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous)
                    .stroke(isSelected ? AppColor.accent : .clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("\(minutes) dakika"))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    DailyGoalSheet(settings: SettingsStore())
}
