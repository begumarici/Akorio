//
//  AppBackground.swift
//  Akorio
//

import SwiftUI

/// The v2 screen background: a soft peach gradient with a faint warm glow in
/// the top corner.
struct AppBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [AppColor.background, AppColor.backgroundDeep],
                startPoint: .top,
                endPoint: .bottom
            )

            RadialGradient(
                colors: [AppColor.accent.opacity(0.12), .clear],
                center: .topTrailing,
                startRadius: 0,
                endRadius: 360
            )
        }
        .ignoresSafeArea()
    }
}

#Preview {
    AppBackground()
}
