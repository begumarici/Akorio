//
//  PracticeSummaryView.swift
//  Akorio
//
//  Created by Begüm Arıcı on 29.09.2026.
//

import SwiftUI

struct PracticeSummaryView: View {
    let summary: PracticeSessionSummary
    let onRepeat: () -> Void
    let onReturnHome: () -> Void

    private var durationText: String {
        let minutes = summary.durationSeconds / 60
        let seconds = summary.durationSeconds % 60

        return String(format: "%02d:%02d", minutes, seconds)
    }

    private var goalCaption: String? {
        guard let targetMinutes = summary.targetDurationMinutes else { return nil }

        if summary.goalCompleted {
            return String(format: String(localized: "%lld dk hedef tamamlandı"), targetMinutes)
        }

        return String(format: String(localized: "Hedef: %lld dk"), targetMinutes)
    }

    private var goalProgress: Double? {
        guard let targetMinutes = summary.targetDurationMinutes else { return nil }
        let targetSeconds = max(targetMinutes * 60, 1)
        return min(Double(summary.durationSeconds) / Double(targetSeconds), 1)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                celebrationHeader
                durationCard
                statisticsRow
                practicedChordsCard
            }
            .padding(20)
            .akorioContentWidth()
        }
        // On-device iOS 26.x lets a fitting page rubber-band in every
        // direction; only bounce when the content actually overflows.
        .scrollBounceBehavior(.basedOnSize, axes: [.vertical, .horizontal])
        .akorioIntegralWidth()
        .safeAreaInset(edge: .bottom, spacing: 0) {
            actionBar
        }
    }

    private var celebrationHeader: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(AppColor.accentSoft)
                    .frame(width: 104, height: 104)

                Circle()
                    .stroke(AppColor.accent.opacity(0.35), lineWidth: 2)
                    .frame(width: 88, height: 88)

                Image(systemName: summary.goalCompleted ? "trophy.fill" : "checkmark")
                    .font(.system(size: 38, weight: .bold))
                    .foregroundColor(AppColor.accent)

                Image(systemName: "sparkle")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(AppColor.accentLight)
                    .offset(x: 54, y: -40)

                Image(systemName: "sparkle")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(AppColor.accent)
                    .offset(x: -52, y: 34)
            }
            .accessibilityHidden(true)

            Text("Pratik tamamlandı")
                .font(.akorio(AppTypography.Size.largeTitle, .bold))
                .foregroundColor(AppColor.textPrimary)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)

            Text(
                summary.goalCompleted
                    ? String(localized: "Hedefini tamamladın!")
                    : String(localized: "Harika bir çalışma seansı!")
            )
                .font(.akorio(14, .medium))
                .foregroundColor(summary.goalCompleted ? AppColor.accentText : AppColor.textSecondary)
        }
        .padding(.top, 12)
    }

    private var durationCard: some View {
        VStack(spacing: 12) {
            Text("Pratik süresi")
                .textCase(.uppercase)
                .font(.akorio(11, .bold))
                .tracking(0.8)
                .foregroundColor(AppColor.textSecondary)

            Text(durationText)
                .font(.akorio(44, .bold))
                .foregroundColor(AppColor.textPrimary)
                .monospacedDigit()

            if let goalProgress, let goalCaption {
                VStack(spacing: 8) {
                    goalBar(progress: goalProgress)

                    HStack(spacing: 6) {
                        if summary.goalCompleted {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(AppColor.accent)
                                .accessibilityHidden(true)
                        }

                        Text(goalCaption)
                            .foregroundColor(summary.goalCompleted ? AppColor.accentText : AppColor.textSecondary)

                        Spacer()

                        if !summary.goalCompleted {
                            Text(goalProgress, format: .percent.precision(.fractionLength(0)))
                                .foregroundColor(AppColor.textSecondary)
                        }
                    }
                    .font(.akorio(13, .semibold))
                }
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .appCard(padding: 20)
    }

    private var statisticsRow: some View {
        HStack(spacing: 8) {
            SummaryMetricCard(
                icon: "arrow.left.arrow.right",
                title: String(localized: "Akor geçişi"),
                value: "\(summary.chordTransitionCount)"
            )

            SummaryMetricCard(
                icon: "metronome",
                title: String(localized: "BPM"),
                value: "\(summary.bpm)"
            )

            SummaryMetricCard(
                icon: "circle.grid.2x2.fill",
                title: String(localized: "Vuruş/Akor"),
                value: "\(summary.beatsPerChord)"
            )
        }
    }

    private var practicedChordsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("ÇALIŞILAN AKORLAR")
                .font(.akorio(11, .bold))
                .tracking(0.6)
                .foregroundColor(AppColor.textSecondary)

            AkorioFlowLayout(spacing: 8) {
                ForEach(summary.chordLabels, id: \.self) { chord in
                    Text(chord)
                        .font(.akorio(14, .semibold))
                        .foregroundColor(AppColor.accentText)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(AppColor.accentSoft))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard(padding: AppSpacing.md)
    }

    private func goalBar(progress: Double) -> some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(AppColor.track)
                Capsule()
                    .fill(AppGradient.accent)
                    .frame(width: max(proxy.size.height, proxy.size.width * progress))
            }
        }
        .frame(height: 12)
        .accessibilityElement()
        .accessibilityLabel("Hedef")
        .accessibilityValue(Text(progress, format: .percent.precision(.fractionLength(0))))
    }

    private var actionBar: some View {
        VStack(spacing: 10) {
            Button("Ana Sayfaya Dön", action: onReturnHome)
                .buttonStyle(AppPrimaryButtonStyle())

            Button(action: onRepeat) {
                Text("Tekrar Pratik Yap")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(AppSecondaryButtonStyle())
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .akorioContentWidth()
        .background(AppColor.background.opacity(0.96))
    }
}

private struct SummaryMetricCard: View {
    let icon: String
    let title: String
    let value: String

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(AppColor.accent)

            Text(value)
                .font(.akorio(22, .bold))
                .foregroundColor(AppColor.textPrimary)

            Text(title)
                .font(.akorio(11, .medium))
                .foregroundColor(AppColor.textSecondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: 94)
        .appCard(padding: 6, radius: AppRadius.medium)
        .accessibilityElement(children: .combine)
    }
}
