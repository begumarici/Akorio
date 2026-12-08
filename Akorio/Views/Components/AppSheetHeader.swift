//
//  AppSheetHeader.swift
//  Akorio
//

import SwiftUI

/// Title and a "Bitti" button that closes the sheet.
struct AppSheetHeader: View {
    let title: LocalizedStringKey

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        HStack {
            Text(title)
                .font(.akorio(AppTypography.Size.title, .bold))
                .foregroundColor(AppColor.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button("Bitti") { dismiss() }
                .font(.akorio(AppTypography.Size.headline, .semibold))
                .foregroundColor(AppColor.accentText)
                .frame(minWidth: 44, minHeight: 44)
        }
    }
}
