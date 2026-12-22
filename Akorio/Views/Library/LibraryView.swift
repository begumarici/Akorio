//
//  LibraryView.swift
//  Akorio
//

import SwiftUI

/// Root of the Library tab: reference material to look things up in.
struct LibraryView: View {
    let viewModel: AppViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header

                HubEntryCard(
                    icon: "square.grid.3x3",
                    title: "Akorlar",
                    subtitle: "Akorların basışlarını ve parmak pozisyonlarını incele.",
                    action: viewModel.router.goToChordLibrary
                )

                HubEntryCard(
                    icon: "arrow.up.arrow.down",
                    title: "Ritimler",
                    subtitle: "Ritim kalıplarını dinle, vuruş yönlerini incele.",
                    action: viewModel.router.goToRhythmLibrary
                )
            }
            .padding(20)
            .akorioContentWidth()
        }
        .scrollBounceBehavior(.basedOnSize, axes: [.vertical, .horizontal])
        .akorioIntegralWidth()
    }

    private var header: some View {
        HStack(alignment: .top, spacing: AppSpacing.xs) {
            Capsule()
                .fill(AppColor.accent)
                .frame(width: 4)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text("Akor & Ritim Kütüphanesi")
                    .font(.akorio(28, .bold))
                    .foregroundColor(AppColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("Akorların basışlarını ve ritim kalıplarını incele, öğren ve pratiğine dahil et.")
                    .font(.akorio(14))
                    .foregroundColor(AppColor.textSecondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

#Preview {
    ZStack {
        AppBackground()
        LibraryView(viewModel: AppViewModel())
    }
}
