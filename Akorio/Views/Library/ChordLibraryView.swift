//
//  ChordLibraryView.swift
//  Akorio
//
//  Created by Begüm Arıcı on 15.09.2026.
//

import SwiftUI

struct ChordLibraryView: View {
    let viewModel: AppViewModel

    @State private var selectedRoot: String = "C"
    @State private var selectedQuality: ChordQuality = .major
    @State private var sound = ChordSoundEngine()

    private var identity: ChordIdentity {
        ChordIdentity(root: selectedRoot, quality: selectedQuality)
    }

    private var shape: ChordShape? {
        ChordShapeLibrary.shape(root: selectedRoot, quality: selectedQuality)
    }

    var body: some View {
        // The height lets the spacers centre the diagram while a short screen can still scroll.
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: AppSpacing.lg) {
                    AppNavHeader(title: String(localized: "Akorlar")) {
                        viewModel.router.goBack()
                    }
                    .padding(.horizontal, AppSpacing.screenMargin)

                    Spacer(minLength: 0)

                    chordDisplay
                        .padding(.horizontal, AppSpacing.screenMargin)

                    Spacer(minLength: 0)

                    chipRow(
                        title: "KÖK NOTA",
                        options: akorioRootNotes,
                        selection: selectedRoot,
                        label: { $0 },
                        onSelect: { selectedRoot = $0 }
                    )

                    chipRow(
                        title: "AKOR TİPİ",
                        options: ChordQuality.allCases,
                        selection: selectedQuality,
                        label: \.displayName,
                        onSelect: { selectedQuality = $0 }
                    )
                }
                .padding(.vertical, AppSpacing.screenMargin)
                .akorioContentWidth()
                .frame(minHeight: proxy.size.height)
            }
        }
        .scrollBounceBehavior(.basedOnSize, axes: [.vertical, .horizontal])
        .akorioIntegralWidth()
        .onDisappear { sound.stop() }
    }

    private var chordDisplay: some View {
        VStack(spacing: AppSpacing.md) {
            Text(identity.label)
                .font(.akorio(44, .bold))
                .foregroundColor(AppColor.textPrimary)

            if let shape {
                ChordDiagramView(shape: shape, scale: 2)

                Button {
                    sound.play(shape)
                } label: {
                    Label("Dinle", systemImage: "speaker.wave.2.fill")
                }
                .buttonStyle(AppSecondaryButtonStyle())
            } else {
                Text("Bu akor tipi için pozisyon henüz eklenmedi")
                    .font(.akorio(14))
                    .foregroundColor(AppColor.textSecondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 300)
        .appCard(padding: AppSpacing.md)
    }

    private func chipRow<Option: Hashable>(
        title: LocalizedStringKey,
        options: [Option],
        selection: Option,
        label: @escaping (Option) -> String,
        onSelect: @escaping (Option) -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text(title)
                .sectionHeaderStyle()
                .padding(.horizontal, AppSpacing.screenMargin)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: AppSpacing.xs) {
                    ForEach(options, id: \.self) { option in
                        let isSelected = option == selection

                        Button {
                            AkorioHaptics.selection(enabled: viewModel.settings.hapticEnabled)
                            onSelect(option)
                        } label: {
                            Text(verbatim: label(option))
                                .font(.akorio(15, .semibold))
                                .foregroundColor(isSelected ? AppColor.textOnAccent : AppColor.textSecondary)
                                .padding(.horizontal, AppSpacing.sm)
                                .frame(minWidth: 48, minHeight: 44)
                                .background(Capsule().fill(isSelected ? AnyShapeStyle(AppGradient.accent) : AnyShapeStyle(AppColor.surface)))
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                    }
                }
                .padding(.horizontal, AppSpacing.screenMargin)
            }
        }
    }
}

#Preview {
    ZStack {
        AppBackground()
        ChordLibraryView(viewModel: AppViewModel())
    }
}
