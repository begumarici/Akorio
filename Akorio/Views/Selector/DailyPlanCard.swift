//
//  DailyPlanCard.swift
//  Akorio
//

import SwiftUI

/// What each exercise in the plan will open with.
struct DailyPlanContent {
    let fingerExercise: FingerExercise
    let chordLabels: [String]
    let rhythmPattern: RhythmPattern
    let reasons: [PracticeKind: DailyPlanReason]

    func title(for kind: PracticeKind) -> String {
        switch kind {
        case .finger: fingerExercise.title
        case .chord: chordLabels.joined(separator: ", ")
        case .rhythm: rhythmPattern.title
        }
    }
}

/// Today's exercises on the home screen. The next one opens up to show what will be played.
struct DailyPlanCard: View {
    let plan: DailyPlan
    let content: DailyPlanContent
    let onSelect: (DailyPlanItem) -> Void
    let onBrowse: () -> Void

    var body: some View {
        VStack(spacing: AppSpacing.xxs) {
            ForEach(plan.items, id: \.kind) { item in
                Button {
                    onSelect(item)
                } label: {
                    if item == plan.nextItem {
                        DailyPlanNextItem(item: item, content: content)
                    } else {
                        DailyPlanRow(
                            item: item,
                            detail: content.title(for: item.kind),
                            reason: content.reasons[item.kind]?.text
                        )
                    }
                }
                .buttonStyle(AppPressableCardStyle())
            }

            if plan.nextItem == nil {
                DailyPlanFinishedPanel(onBrowse: onBrowse)
            }
        }
        .appCard(padding: AppSpacing.xs)
        .akorioAnimation(.spring(response: 0.4, dampingFraction: 0.85), value: plan)
    }
}

// MARK: - Next exercise
private struct DailyPlanNextItem: View {
    let item: DailyPlanItem
    let content: DailyPlanContent

    private static let visibleChordCount = 3

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(item.kind.planTitle)
                    .font(.akorio(20, .bold))
                    .foregroundColor(AppColor.textPrimary)
                Text(verbatim: subtitle)
                    .font(.akorio(14))
                    .foregroundColor(AppColor.textSecondary)
                    .multilineTextAlignment(.leading)
                if let reason = content.reasons[item.kind]?.text {
                    Text(verbatim: reason)
                        .font(.akorio(13, .semibold))
                        .foregroundColor(AppColor.accentText)
                        .multilineTextAlignment(.leading)
                }
            }

            drawing
                .frame(maxWidth: .infinity)

            HStack(spacing: AppSpacing.xs) {
                Image(systemName: "play.fill")
                    .accessibilityHidden(true)
                Text("Başla")
            }
            .font(.akorio(AppTypography.Size.headline, .semibold))
            .foregroundColor(AppColor.textOnAccent)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(Capsule().fill(AppGradient.accent))
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.medium)
                .fill(AppColor.accentSoft)
        )
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var subtitle: String {
        let minutes = String(format: String(localized: "%lld dk"), item.remainingMinutes)
        // The diagrams already name the chords.
        return item.kind == .chord ? minutes : "\(minutes) · \(content.title(for: item.kind))"
    }

    @ViewBuilder
    private var drawing: some View {
        switch item.kind {
        case .finger:
            FingerFretboardThumbnail(exercise: content.fingerExercise)
                .frame(height: 88)
        case .chord:
            chordDiagrams
        case .rhythm:
            RhythmNotationView(pattern: content.rhythmPattern)
                .frame(height: 52)
        }
    }

    private var chordDiagrams: some View {
        let hiddenCount = content.chordLabels.count - Self.visibleChordCount

        return HStack(spacing: AppSpacing.sm) {
            ForEach(content.chordLabels.prefix(Self.visibleChordCount), id: \.self) { label in
                VStack(spacing: AppSpacing.xxs) {
                    Text(verbatim: label)
                        .font(.akorio(15, .bold))
                        .foregroundColor(AppColor.textPrimary)
                    ChordDiagramView(shape: ChordShapeLibrary.shape(for: label), scale: 0.75)
                }
                .frame(maxWidth: .infinity)
            }

            if hiddenCount > 0 {
                Text(verbatim: "+\(hiddenCount)")
                    .font(.akorio(15, .bold))
                    .foregroundColor(AppColor.accentText)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: content.title(for: .chord)))
    }
}

// MARK: - Finished
/// Takes the place of the next exercise once everything is done.
private struct DailyPlanFinishedPanel: View {
    let onBrowse: () -> Void

    var body: some View {
        VStack(spacing: AppSpacing.md) {
            Image(systemName: "checkmark")
                .font(.akorio(26, .bold))
                .foregroundColor(AppColor.accent)
                .frame(width: 64, height: 64)
                .background(Circle().fill(AppColor.surface))
                .accessibilityHidden(true)

            VStack(spacing: AppSpacing.xxs) {
                Text("Bugünkü planın tamam!")
                    .font(.akorio(20, .bold))
                    .foregroundColor(AppColor.textPrimary)
                Text("Daha fazla çalmak istersen diğer pratiklere göz at.")
                    .font(.akorio(14))
                    .foregroundColor(AppColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.center)

            Button("Pratiklere Git", action: onBrowse)
                .buttonStyle(AppSecondaryButtonStyle())
        }
        .frame(maxWidth: .infinity)
        .padding(AppSpacing.lg)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.medium)
                .fill(AppColor.accentSoft)
        )
    }
}

// MARK: - Other exercises
private struct DailyPlanRow: View {
    let item: DailyPlanItem
    let detail: String
    let reason: String?

    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            Image(systemName: item.kind.icon)
                .font(.akorio(18, .semibold))
                .foregroundColor(AppColor.accentText)
                .frame(width: 44, height: 44)
                .background(
                    RoundedRectangle(cornerRadius: AppRadius.small)
                        .fill(AppColor.accentSoft)
                )
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.kind.planTitle)
                    .font(.akorio(16, .semibold))
                    .foregroundColor(item.isDone ? AppColor.textSecondary : AppColor.textPrimary)
                Text(verbatim: subtitle)
                    .font(.akorio(13))
                    .foregroundColor(AppColor.textSecondary)
                    .lineLimit(1)
                if !item.isDone, let reason {
                    Text(verbatim: reason)
                        .font(.akorio(12, .semibold))
                        .foregroundColor(AppColor.accentText)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if item.isDone {
                HStack(spacing: AppSpacing.xs) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.akorio(14, .semibold))
                        .foregroundColor(AppColor.textTertiary)
                        .accessibilityLabel(Text("Tekrar et"))
                    Image(systemName: "checkmark.circle.fill")
                        .font(.akorio(22, .semibold))
                        .foregroundColor(AppColor.accent)
                        .accessibilityLabel(Text("Tamamlandı"))
                }
                .padding(.trailing, AppSpacing.xxs)
            } else {
                Image(systemName: "chevron.right")
                    .font(.akorio(14, .semibold))
                    .foregroundColor(AppColor.textTertiary)
                    .padding(.trailing, AppSpacing.xs)
                    .accessibilityHidden(true)
            }
        }
        .padding(AppSpacing.xs)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var subtitle: String {
        let minutes = String(format: String(localized: "%lld dk"), item.isDone ? item.minutes : item.remainingMinutes)
        return item.isDone ? minutes : "\(minutes) · \(detail)"
    }
}

private extension PracticeKind {
    var icon: String {
        switch self {
        case .finger: "hand.raised.fingers.spread"
        case .chord: "guitars.fill"
        case .rhythm: "music.note"
        }
    }

    var planTitle: LocalizedStringKey {
        switch self {
        case .finger: "Parmak ısınması"
        case .chord: "Akor geçişi"
        case .rhythm: "Ritim"
        }
    }
}

#Preview {
    @Previewable @State var doneCount = 0

    let minutes: [(PracticeKind, Int)] = [(.finger, 1), (.chord, 3), (.rhythm, 6)]
    let items = minutes.enumerated().map { index, entry in
        DailyPlanItem(kind: entry.0, minutes: entry.1, remainingMinutes: index < doneCount ? 0 : entry.1)
    }

    ZStack {
        AppBackground()
        // Tap any exercise to finish the next one.
        DailyPlanCard(
            plan: DailyPlan(items: items),
            content: DailyPlanContent(
                fingerExercise: FingerExerciseCatalog.exercises[0],
                chordLabels: ["Am", "Em", "G", "C", "D"],
                rhythmPattern: RhythmCatalog.patterns[1],
                reasons: [.finger: .newExercise, .chord: .allNewChords, .rhythm: .targetTempo(70)]
            ),
            onSelect: { _ in doneCount = (doneCount + 1) % 4 },
            onBrowse: { doneCount = 0 }
        )
        .padding(20)
    }
}
