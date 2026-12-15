//
//  FingerExercisesView.swift
//  Akorio
//

import SwiftData
import SwiftUI

struct FingerExercisesView: View {
    let viewModel: AppViewModel

    private static let columns = [
        GridItem(.flexible(), spacing: AppSpacing.sm),
        GridItem(.flexible(), spacing: AppSpacing.sm),
    ]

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

                LazyVGrid(columns: Self.columns, spacing: AppSpacing.sm) {
                    ForEach(FingerExerciseCatalog.exercises) { exercise in
                        Button {
                            viewModel.router.goToFingerSession(FingerSessionPlan(
                                exercise: exercise,
                                startBPM: exercise.startingBPM(from: fingerSessions)
                            ))
                        } label: {
                            FingerExerciseCard(exercise: exercise)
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

private struct FingerExerciseCard: View {
    let exercise: FingerExercise

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            FingerFretboardThumbnail(exercise: exercise)
                .padding(AppSpacing.xs)
                .frame(height: 88)
                .background(
                    RoundedRectangle(cornerRadius: AppRadius.small)
                        .fill(AppColor.accentSoft)
                )

            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: exercise.title)
                    .font(.akorio(15, .semibold))
                    .foregroundColor(AppColor.textPrimary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2, reservesSpace: true)
                    .minimumScaleFactor(0.8)
                Text(verbatim: exercise.level.title)
                    .font(.akorio(13))
                    .foregroundColor(AppColor.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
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
