//
//  PracticePlanView.swift
//  Akorio
//

import SwiftUI

struct PracticePlanView: View {
    @Bindable var viewModel: AppViewModel
    let onBack: () -> Void
    let onStart: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                selectedChords
                PracticePlanControls(viewModel: viewModel, showsExplanations: false)
            }
            .padding(20)
            .akorioContentWidth()
        }
        .scrollBounceBehavior(.basedOnSize, axes: [.vertical, .horizontal])
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .safeAreaInset(edge: .bottom) {
            Button("Pratiğe Başla", action: onStart)
                .buttonStyle(AppPrimaryButtonStyle())
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 8)
                .akorioContentWidth()
                .background(AppColor.background.opacity(0.96))
        }
    }

    private var header: some View {
        AppNavHeader(title: String(localized: "Pratik planı"), onBack: onBack)
    }

    private var selectedChords: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                sectionTitle("SEÇİLEN AKORLAR")

                Text(selectedChordSummary)
                    .font(.akorio(16, .semibold))
                    .foregroundColor(AppColor.textPrimary)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            Text(String(format: String(localized: "%@ akor"), "\(viewModel.chords.count)"))
                .font(.akorio(12, .semibold))
                .foregroundColor(AppColor.accentText)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Capsule().fill(AppColor.accentSoft))
        }
        .appCard(padding: AppSpacing.sm, radius: AppRadius.medium)
    }

    private var selectedChordSummary: String {
        let visibleChords = viewModel.chords.prefix(4).map(\.label)
        let remainingCount = viewModel.chords.count - visibleChords.count
        let summary = visibleChords.joined(separator: ", ")

        guard remainingCount > 0 else { return summary }
        return "\(summary) +\(remainingCount)"
    }

    private func sectionTitle(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .textCase(.uppercase)
            .font(.akorio(11, .bold))
            .tracking(0.6)
            .foregroundColor(AppColor.textSecondary)
    }
}

#Preview {
    let viewModel = AppViewModel()
    viewModel.chords = ["Am", "Em", "G"].map(ChordItem.init(label:))

    return ZStack {
        AppBackground()
        PracticePlanView(viewModel: viewModel, onBack: {}, onStart: {})
    }
}
