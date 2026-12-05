//
//  DailyGoalRing.swift
//  Akorio
//

import SwiftUI

struct DailyGoalRing: View {
    let progress: DailyProgress
    var diameter: CGFloat = 92
    var lineWidth: CGFloat = 9

    private var practicedMinutes: Int { progress.todaySeconds / 60 }

    var body: some View {
        ZStack {
            Circle()
                .stroke(AppColor.track, lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: progress.fraction)
                .stroke(
                    AngularGradient(
                        colors: [AppColor.accentLight, AppColor.accent],
                        center: .center,
                        startAngle: .degrees(0),
                        endAngle: .degrees(360 * max(progress.fraction, 0.01))
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))

            if progress.isGoalMet {
                Image(systemName: "checkmark")
                    .font(.akorioFixed(26, .bold))
                    .foregroundColor(AppColor.accent)
            } else {
                Text(progress.fraction, format: .percent.precision(.fractionLength(0)))
                    .font(.akorioFixed(22, .bold))
                    .foregroundColor(AppColor.textPrimary)
                    .monospacedDigit()
                    .contentTransition(.numericText())
            }
        }
        .frame(width: diameter, height: diameter)
        .akorioAnimation(.easeOut(duration: 0.6), value: progress.fraction)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Günlük hedef"))
        .accessibilityValue(Text("\(practicedMinutes) / \(progress.goalMinutes) dk"))
    }
}

#Preview {
    HStack(spacing: 20) {
        DailyGoalRing(progress: DailyProgress(todaySeconds: 0, goalMinutes: 10, week: []))
        DailyGoalRing(progress: DailyProgress(todaySeconds: 360, goalMinutes: 10, week: []))
        DailyGoalRing(progress: DailyProgress(todaySeconds: 900, goalMinutes: 10, week: []))
    }
    .padding()
    .background(AppBackground())
}
