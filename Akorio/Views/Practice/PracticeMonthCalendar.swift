//
//  PracticeMonthCalendar.swift
//  Akorio
//

import SwiftUI

struct PracticeMonthCalendar: View {
    let sessions: [PracticeSession]
    let goalMinutes: Int

    @State private var month = Date()

    private let calendar = Calendar.autoupdatingCurrent
    private let cellSize: CGFloat = 34

    private var progress: MonthProgress {
        MonthProgressCalculator.calculate(month: month, from: sessions, goalMinutes: goalMinutes, calendar: calendar)
    }

    /// Latest day of a still-running streak: today if practiced, else yesterday.
    private var streakHead: Date? {
        let today = calendar.startOfDay(for: Date())
        let practiced = Set(sessions.map { calendar.startOfDay(for: $0.completedAt) })
        if practiced.contains(today) { return today }
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: today) else { return nil }
        return practiced.contains(yesterday) ? yesterday : nil
    }

    private var isCurrentMonth: Bool {
        calendar.isDate(month, equalTo: Date(), toGranularity: .month)
    }

    var body: some View {
        let progress = progress

        VStack(spacing: AppSpacing.sm) {
            monthHeader
            weekdayHeader
            grid(progress)
            summary(progress)
        }
        .appCard(padding: AppSpacing.md, radius: AppRadius.large)
        .gesture(
            DragGesture(minimumDistance: 30)
                .onEnded { value in
                    guard abs(value.translation.width) > abs(value.translation.height) else { return }
                    shiftMonth(by: value.translation.width < 0 ? 1 : -1)
                }
        )
    }

    // MARK: - Header
    private var monthHeader: some View {
        HStack {
            Text(month, format: .dateTime.month(.wide).year())
                .font(.akorio(17, .bold))
                .foregroundColor(AppColor.textPrimary)

            Spacer()

            monthButton(systemImage: "chevron.left", label: "Önceki ay", isEnabled: true) {
                shiftMonth(by: -1)
            }
            monthButton(systemImage: "chevron.right", label: "Sonraki ay", isEnabled: !isCurrentMonth) {
                shiftMonth(by: 1)
            }
        }
    }

    private func monthButton(
        systemImage: String,
        label: LocalizedStringKey,
        isEnabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.akorio(14, .semibold))
                .foregroundColor(isEnabled ? AppColor.accentText : AppColor.textTertiary.opacity(0.5))
                .frame(width: 36, height: 36)
        }
        .disabled(!isEnabled)
        .accessibilityLabel(Text(label))
    }

    private func summary(_ progress: MonthProgress) -> some View {
        VStack(spacing: AppSpacing.sm) {
            Rectangle()
                .fill(AppColor.stroke)
                .frame(height: 1)

            HStack {
                Text("Bu ay")
                    .font(.akorio(13, .medium))
                    .foregroundColor(AppColor.textSecondary)

                Spacer()

                Text(String(
                    format: String(localized: "%@ · %lld gün"),
                    formattedDuration(progress.totalSeconds),
                    progress.practicedDayCount
                ))
                .font(.akorio(14, .semibold))
                .foregroundColor(AppColor.textPrimary)
                .monospacedDigit()
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var weekdayHeader: some View {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let ordered = Array(symbols[(calendar.firstWeekday - 1)...] + symbols[..<(calendar.firstWeekday - 1)])

        return HStack(spacing: 0) {
            ForEach(Array(ordered.enumerated()), id: \.offset) { _, symbol in
                Text(symbol)
                    .font(.akorio(11, .semibold))
                    .foregroundColor(AppColor.textTertiary)
                    .frame(maxWidth: .infinity)
            }
        }
        .accessibilityHidden(true)
    }

    // MARK: - Grid
    private func grid(_ progress: MonthProgress) -> some View {
        let cells = progress.cells
        let head = streakHead

        return VStack(spacing: 6) {
            ForEach(0..<(cells.count / 7), id: \.self) { week in
                HStack(spacing: 0) {
                    ForEach(0..<7, id: \.self) { column in
                        let index = week * 7 + column
                        cell(
                            cells[index],
                            isStreakHead: cells[index]?.date == head,
                            joinsPrevious: column > 0 && cells[index - 1]?.isPracticed == true,
                            joinsNext: column < 6 && cells[index + 1]?.isPracticed == true
                        )
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func cell(_ day: MonthDay?, isStreakHead: Bool, joinsPrevious: Bool, joinsNext: Bool) -> some View {
        if let day {
            ZStack {
                if day.isPracticed {
                    HStack(spacing: 0) {
                        AppColor.accentSoft.opacity(joinsPrevious ? 1 : 0)
                        AppColor.accentSoft.opacity(joinsNext ? 1 : 0)
                    }
                    .frame(height: cellSize)
                }

                Circle()
                    .fill(fill(for: day, isStreakHead: isStreakHead))
                    .frame(width: cellSize, height: cellSize)

                Text("\(calendar.component(.day, from: day.date))")
                    .font(.akorio(13, day.state == .goalMet || day.isToday || isStreakHead ? .bold : .medium))
                    .foregroundColor(textColor(for: day, isStreakHead: isStreakHead))
                    .monospacedDigit()
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(day.date, format: .dateTime.day().month(.wide)))
            .accessibilityValue(Text(accessibilityValue(for: day)))
        } else {
            Color.clear
                .frame(maxWidth: .infinity)
                .frame(height: cellSize)
        }
    }

    private func fill(for day: MonthDay, isStreakHead: Bool) -> AnyShapeStyle {
        if isStreakHead { return AnyShapeStyle(AppGradient.accent) }
        if day.isToday { return AnyShapeStyle(AppColor.track) }
        return switch day.state {
        case .goalMet: AnyShapeStyle(AppGradient.accent)
        case .practiced: AnyShapeStyle(AppColor.accentSoft)
        case .none: AnyShapeStyle(Color.clear)
        }
    }

    private func textColor(for day: MonthDay, isStreakHead: Bool) -> Color {
        if isStreakHead { return AppColor.textOnAccent }
        if day.isToday { return AppColor.accentText }
        return switch day.state {
        case .goalMet: AppColor.textOnAccent
        case .practiced: AppColor.accentText
        case .none: day.isFuture ? AppColor.textTertiary.opacity(0.6) : AppColor.textSecondary
        }
    }

    private func accessibilityValue(for day: MonthDay) -> String {
        switch day.state {
        case .goalMet: String(localized: "Hedef tamamlandı")
        case .practiced: String(format: String(localized: "%lld dk pratik"), day.seconds / 60)
        case .none: String(localized: "Pratik yok")
        }
    }

    // MARK: - Helpers
    private func shiftMonth(by value: Int) {
        guard let next = calendar.date(byAdding: .month, value: value, to: month) else { return }
        guard next <= Date() || calendar.isDate(next, equalTo: Date(), toGranularity: .month) else { return }
        withAnimation(.easeInOut(duration: 0.2)) {
            month = next
        }
    }

    private func formattedDuration(_ seconds: Int) -> String {
        let totalMinutes = seconds / 60
        let hours = totalMinutes / 60
        if hours > 0 {
            return String(format: String(localized: "%lld sa %lld dk"), hours, totalMinutes % 60)
        }
        return String(format: String(localized: "%lld dk"), totalMinutes)
    }
}

#Preview {
    ZStack {
        AppBackground()
        PracticeMonthCalendar(sessions: [], goalMinutes: 10)
            .padding()
    }
}
