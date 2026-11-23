//
//  SplashView.swift
//  Akorio
//
//  Created by Begüm Arıcı on 6.08.2026.
//

import SwiftUI

struct SplashView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    var body: some View {
        ZStack(alignment: .top) {
            AppBackground()

            Image("HomeHeroGuitar")
                .resizable()
                .scaledToFill()
                .frame(maxWidth: .infinity)
                .frame(height: 340, alignment: .top)
                .clipped()
                .mask(
                    LinearGradient(
                        colors: [.black, .black, .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .ignoresSafeArea(edges: .top)
                .accessibilityHidden(true)

            VStack(spacing: 14) {
                Text("Akorio")
                    .font(.akorio(48, .bold))
                    .foregroundColor(AppColor.textPrimary)

                Capsule()
                    .fill(AppColor.accent)
                    .frame(width: 48, height: 4)
                    .accessibilityHidden(true)
            }
            .frame(maxHeight: .infinity)
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared || reduceMotion ? 0 : 12)
        }
        .onAppear {
            withAnimation(.easeOut(duration: reduceMotion ? 0.2 : 0.6)) {
                appeared = true
            }
        }
    }
}

#Preview {
    SplashView()
}
