//
//  ChordLevelsView.swift
//  Akorio
//

import SwiftUI

/// Chord transition exercises: pick a level, then its chords.
struct ChordLevelsView: View {
    let viewModel: AppViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                AppNavHeader(title: String(localized: "Akor Geçiş Egzersizleri")) {
                    viewModel.router.goBack()
                }

                Text("Akorları seviyene göre seç, geçiş pratiğine en doğru yerden başla.")
                    .font(.akorio(15))
                    .foregroundColor(AppColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(spacing: 12) {
                    ForEach(Array(ChordLevel.allCases.enumerated()), id: \.element) { index, level in
                        LevelRow(level: level, intensity: index) {
                            viewModel.openLevel(level)
                        }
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

// MARK: - Level row
private struct LevelRow: View {
    let level: ChordLevel
    /// 0 (easiest) ... 3 (hardest): the icon tile gets stronger with level.
    let intensity: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                iconTile

                // The akor count sits next to the title (not at the card's
                // edge) so the subtitle keeps the full text width. A narrow
                // column made one subtitle wrap to a third line and that card
                // taller than the others.
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(level.title)
                            .font(.akorio(16, .semibold))
                            .foregroundColor(AppColor.textPrimary)

                        Spacer(minLength: 4)

                        Text(String(format: String(localized: "%@ akor"), "\(level.chordLabels.count)"))
                            .font(.akorio(12, .semibold))
                            .foregroundColor(AppColor.accentText)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(AppColor.accentSoft))
                    }

                    Text(level.subtitle)
                        .font(.akorio(13))
                        .foregroundColor(AppColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Image(systemName: "chevron.right")
                    .font(.akorio(14, .semibold))
                    .foregroundColor(AppColor.textTertiary)
            }
            .appCard()
        }
        .buttonStyle(AppPressableCardStyle())
    }

    private var iconTile: some View {
        Image(systemName: level.icon)
            .font(.akorio(22, .semibold))
            .foregroundColor(AppColor.textOnAccent)
            .frame(width: 56, height: 56)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.medium)
                    .fill(tileStyle)
            )
    }

    private var tileStyle: AnyShapeStyle {
        switch intensity {
        case 0: AnyShapeStyle(AppGradient.accent.opacity(0.45))
        case 1: AnyShapeStyle(AppGradient.accent.opacity(0.75))
        case 2: AnyShapeStyle(AppGradient.accent)
        default: AnyShapeStyle(AppGradient.brown)
        }
    }
}

#Preview {
    ZStack {
        AppBackground()
        ChordLevelsView(viewModel: AppViewModel())
    }
}
