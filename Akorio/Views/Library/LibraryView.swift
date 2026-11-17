//
//  LibraryView.swift
//  Akorio
//
//  Created by Begüm Arıcı on 15.09.2026.
//

import SwiftUI

struct LibraryView: View {
    @State private var selectedRoot: String = "C"
    @State private var selectedQuality: ChordQuality = .major

    private var identity: ChordIdentity {
        ChordIdentity(root: selectedRoot, quality: selectedQuality)
    }

    private var shape: ChordShape? {
        ChordShapeLibrary.shape(root: selectedRoot, quality: selectedQuality)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            header
            selectionSection
            chordSection
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .akorioContentWidth()
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private var rootColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 8), count: 6)
    }

    private var qualityColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 8), count: 5)
    }

    private let chordCardHeight: CGFloat = 210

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

    // MARK: - Chord selection
    private var selectionSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("AKORU SEÇ")
                .sectionHeaderStyle()

            VStack(alignment: .leading, spacing: 10) {
                Text("KÖK NOTA")
                    .sectionHeaderStyle()

                LazyVGrid(columns: rootColumns, spacing: 8) {
                    ForEach(akorioRootNotes, id: \.self) { root in
                        selectorButton(label: root, isSelected: root == selectedRoot) {
                            selectedRoot = root
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("AKOR TİPİ")
                    .sectionHeaderStyle()

                LazyVGrid(columns: qualityColumns, spacing: 8) {
                    ForEach(ChordQuality.allCases) { quality in
                        selectorButton(label: quality.displayName, isSelected: quality == selectedQuality) {
                            selectedQuality = quality
                        }
                    }
                }
            }
        }
    }

    private func selectorButton(label: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.akorio(14, isSelected ? .bold : .medium))
                .foregroundColor(isSelected ? AppColor.accentText : AppColor.textPrimary)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 44)
                .background(
                    RoundedRectangle(cornerRadius: AppRadius.small)
                        .fill(isSelected ? AppColor.accentSoft : AppColor.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: AppRadius.small)
                                .stroke(isSelected ? AppColor.accent : AppColor.stroke, lineWidth: isSelected ? 2 : 1)
                        )
                )
        }
        .buttonStyle(AkorioPressableCardStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .akorioAnimation(.spring(response: 0.25, dampingFraction: 0.75), value: isSelected)
    }

    // MARK: - Diagram
    private var chordSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("AKOR POZİSYONU")
                .sectionHeaderStyle()

            if let shape {
                VStack(spacing: 12) {
                    Text(identity.label)
                        .font(.akorio(28, .bold))
                        .foregroundColor(AppColor.textPrimary)

                    ChordDiagramView(shape: shape, scale: 1.55)
                }
                .frame(maxWidth: .infinity)
                .frame(height: chordCardHeight)
                .appCard(padding: 0)
            } else {
                Text("Bu akor tipi için pozisyon henüz eklenmedi")
                    .font(.akorio(14))
                    .foregroundColor(AppColor.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 18)
                    .frame(maxWidth: .infinity)
                    .frame(height: chordCardHeight)
                    .appCard(padding: 0)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

private extension Text {
    func sectionHeaderStyle() -> some View {
        self
            .font(.akorio(11, .semibold))
            .tracking(0.6)
            .foregroundColor(AppColor.textSecondary)
    }
}

#Preview {
    ZStack {
        AppBackground()
        LibraryView()
    }
}
