//
//  SavedSetsView.swift
//  Akorio
//
//  Created by Begüm Arıcı on 26.07.2026.
//

import SwiftUI
import SwiftData

struct SavedSetsView: View {
    let viewModel: AppViewModel

    @Query(sort: \SavedChordSet.createdAt, order: .reverse)
    private var savedSets: [SavedChordSet]

    @State private var editingSet: SavedChordSet?
    @State private var editingName = ""
    @Environment(AppDialogCenter.self) private var dialogs

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                if savedSets.isEmpty {
                    emptyState
                } else {
                    VStack(spacing: 10) {
                        ForEach(savedSets) { savedSet in
                            row(for: savedSet)
                                .transition(.opacity.combined(with: .scale(scale: 0.95)))
                        }
                    }
                    .akorioAnimation(.spring(response: 0.3, dampingFraction: 0.8), value: savedSets.map(\.id))
                }
            }
            .padding(20)
            .akorioContentWidth()
        }
        .scrollBounceBehavior(.basedOnSize, axes: [.vertical, .horizontal])
        .akorioIntegralWidth()
    }

    // MARK: - Dialogs
    private func confirmDelete(_ savedSet: SavedChordSet) {
        dialogs.present(AppDialog(
            icon: "trash",
            tone: .danger,
            title: String(format: String(localized: "\"%@\" silinsin mi?"), savedSet.name),
            actions: [
                AppDialogAction(title: String(localized: "Sil"), role: .destructive) { _ in
                    viewModel.savedSets.delete(savedSet)
                },
                AppDialogAction(title: String(localized: "Vazgeç"), role: .cancel),
            ]
        ))
    }

    // MARK: - Header
    private var header: some View {
        AppNavHeader(title: String(localized: "Kayıtlı Setler")) {
            viewModel.router.goBack()
        }
    }

    // MARK: - Empty state
    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "music.note.list")
                .font(.akorio(34))
                .foregroundColor(AppColor.accent)
                .accessibilityHidden(true)
            Text("Pratik ekranında akor seçip kaydettiğinde yeni setler burada listelenir.")
                .font(.akorio(AppTypography.Size.callout))
                .foregroundColor(AppColor.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }

    // MARK: - Row
    private func row(for savedSet: SavedChordSet) -> some View {
        HStack(spacing: 10) {
            if editingSet === savedSet {
                TextField("Set adı", text: $editingName)
                    .font(.akorio(15, .medium))
                    .foregroundColor(AppColor.textPrimary)
                    .textFieldStyle(.plain)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 44)
                    .background(
                        RoundedRectangle(cornerRadius: AppRadius.small)
                            .fill(AppColor.background)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: AppRadius.small)
                            .stroke(AppColor.accent, lineWidth: 2)
                    )
                    .transition(.opacity)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Text(savedSet.name)
                        .font(.akorio(16, .semibold))
                        .foregroundColor(AppColor.textPrimary)
                    Text(savedSet.subtitle)
                        .font(.akorio(13))
                        .foregroundColor(AppColor.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .transition(.opacity)
            }

            HStack(spacing: 8) {
                if editingSet === savedSet {
                    Button {
                        viewModel.savedSets.rename(savedSet, to: editingName)
                        editingSet = nil
                    } label: {
                        Image(systemName: "checkmark")
                    }
                    .buttonStyle(AppIconButtonStyle())
                    .accessibilityLabel("Kaydet")

                    Button {
                        editingSet = nil
                    } label: {
                        Image(systemName: "xmark")
                            .foregroundColor(AppColor.textSecondary)
                    }
                    .buttonStyle(AppIconButtonStyle())
                    .accessibilityLabel("Vazgeç")
                } else {
                    Button {
                        editingSet = savedSet
                        editingName = savedSet.name
                    } label: {
                        Image(systemName: "pencil")
                    }
                    .buttonStyle(AppIconButtonStyle())
                    .accessibilityLabel("Yeniden adlandır")

                    Button {
                        confirmDelete(savedSet)
                    } label: {
                        Image(systemName: "trash")
                            .foregroundColor(AppColor.danger)
                    }
                    .buttonStyle(AppIconButtonStyle())
                    .accessibilityLabel("Sil")
                }
            }
        }
        .appCard(padding: AppSpacing.md, radius: AppRadius.medium)
        .contentShape(Rectangle())
        .onTapGesture {
            guard editingSet == nil else { return }
            viewModel.loadSavedSet(savedSet)
        }
        .akorioAnimation(.spring(response: 0.25, dampingFraction: 1.0), value: editingSet === savedSet)
    }
}

#Preview {
    ZStack {
        AppBackground()
        SavedSetsView(viewModel: AppViewModel())
    }
    .modelContainer(for: [SavedChordSet.self, AppSettings.self, PracticeSession.self], inMemory: true)
    .environment(AppDialogCenter())
}
