//
//  FingerExercisesView.swift
//  Akorio
//

import SwiftData
import SwiftUI

struct FingerExercisesView: View {
    let viewModel: AppViewModel

    @Query(PracticeSession.fingerHistory) private var fingerSessions: [PracticeSession]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                AppNavHeader(title: String(localized: "Parmak Egzersizleri")) {
                    viewModel.router.goBack()
                }

                Text("Parmaklarını güçlendir, hızını artır ve klavyede daha rahat hareket et.")
                    .font(.akorio(15))
                    .foregroundColor(AppColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(spacing: AppSpacing.sm) {
                    ForEach(FingerExerciseCatalog.exercises) { exercise in
                        Button {
                            viewModel.router.goToFingerSession(FingerSessionPlan(
                                exercise: exercise,
                                startBPM: exercise.startingBPM(from: fingerSessions)
                            ))
                        } label: {
                            FingerExerciseRow(exercise: exercise)
                        }
                        .buttonStyle(AppPressableCardStyle())
                    }
                }
            }
            .padding(AppSpacing.screenMargin)
            .akorioContentWidth()
        }
        .scrollBounceBehavior(.basedOnSize, axes: [.vertical, .horizontal])
        .akorioIntegralWidth()
    }
}

private struct FingerExerciseRow: View {
    let exercise: FingerExercise

    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            FingerFretboardThumbnail(exercise: exercise)
                .padding(AppSpacing.xs)
                .frame(width: 76, height: 56)
                .background(
                    RoundedRectangle(cornerRadius: AppRadius.small)
                        .fill(AppColor.accentSoft)
                )

            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: exercise.title)
                    .font(.akorio(16, .semibold))
                    .foregroundColor(AppColor.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(verbatim: exercise.level.title)
                    .font(.akorio(13))
                    .foregroundColor(AppColor.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Image(systemName: "chevron.right")
                .font(.akorio(14, .semibold))
                .foregroundColor(AppColor.textTertiary)
                .accessibilityHidden(true)
        }
        .appCard(padding: AppSpacing.sm)
    }
}

#Preview {
    ZStack {
        AppBackground()
        FingerExercisesView(viewModel: AppViewModel())
    }
    .modelContainer(for: [PracticeSession.self], inMemory: true)
}
