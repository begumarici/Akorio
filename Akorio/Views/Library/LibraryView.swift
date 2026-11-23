//
//  LibraryView.swift
//  Akorio
//
//  Created by Begüm Arıcı on 15.09.2026.
//

import SwiftUI

struct LibraryView: View {
    let viewModel: AppViewModel

    @State private var selectedRoot: String = "C"
    @State private var selectedQuality: ChordQuality = .major

    private var identity: ChordIdentity {
        ChordIdentity(root: selectedRoot, quality: selectedQuality)
    }

    private var shape: ChordShape? {
        ChordShapeLibrary.shape(root: selectedRoot, quality: selectedQuality)
    }

    private var rootIndex: Int { akorioRootNotes.firstIndex(of: selectedRoot) ?? 0 }
    private var qualityIndex: Int { ChordQuality.allCases.firstIndex(of: selectedQuality) ?? 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            header
            chordCard
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 16)
        .akorioContentWidth()
        .frame(maxHeight: .infinity, alignment: .top)
    }

    // MARK: - Header
    private var header: some View {
        HStack(alignment: .top, spacing: AppSpacing.xs) {
            Capsule()
                .fill(AppColor.accent)
                .frame(width: 4)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text("Akor Kütüphanesi")
                    .font(.akorio(28, .bold))
                    .foregroundColor(AppColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("Akorları keşfet, pozisyonlarını gör.")
                    .font(.akorio(14))
                    .foregroundColor(AppColor.textSecondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: - Chord card
    private var chordCard: some View {
        VStack(spacing: 0) {
            chordDisplay
                .frame(maxWidth: .infinity, minHeight: 240, maxHeight: .infinity)

            Rectangle()
                .fill(AppColor.stroke)
                .frame(height: 1)

            PracticePlanWheelRow(
                title: String(localized: "KÖK NOTA"),
                value: rootIndex,
                range: 0...(akorioRootNotes.count - 1),
                hapticEnabled: viewModel.settings.hapticEnabled,
                itemWidth: 56,
                label: { akorioRootNotes[$0] },
                onChange: { selectedRoot = akorioRootNotes[$0] }
            )

            Rectangle()
                .fill(AppColor.stroke)
                .frame(height: 1)

            PracticePlanWheelRow(
                title: String(localized: "AKOR TİPİ"),
                value: qualityIndex,
                range: 0...(ChordQuality.allCases.count - 1),
                hapticEnabled: viewModel.settings.hapticEnabled,
                itemWidth: 76,
                label: { ChordQuality.allCases[$0].displayName },
                onChange: { selectedQuality = ChordQuality.allCases[$0] }
            )
        }
        .appCard(padding: 0)
        .frame(maxHeight: .infinity)
    }

    @ViewBuilder
    private var chordDisplay: some View {
        if let shape {
            VStack(spacing: 12) {
                Text(identity.label)
                    .font(.akorio(32, .bold))
                    .foregroundColor(AppColor.textPrimary)

                ChordDiagramView(shape: shape, scale: 1.8)
            }
        } else {
            Text("Bu akor tipi için pozisyon henüz eklenmedi")
                .font(.akorio(14))
                .foregroundColor(AppColor.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 18)
        }
    }
}

#Preview {
    ZStack {
        AppBackground()
        LibraryView(viewModel: AppViewModel())
    }
}
