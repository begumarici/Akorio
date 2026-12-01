//
//  TunerView.swift
//  Akorio
//
//  Created by Begüm Arıcı on 31.07.2026.
//

import SwiftUI
import UIKit

struct TunerView: View {
    let viewModel: AppViewModel
    /// Set when the tuner is pushed from the Tools tab and needs a back button.
    var onBack: (() -> Void)? = nil

    @State private var engine = TunerEngine()
    @State private var showAllTunedOverlay = false

    private var isInTune: Bool {
        guard let cents = engine.currentPitch?.cents else { return false }
        return abs(cents) < 5
    }

    private var statusColor: Color {
        guard engine.currentPitch != nil else { return AppColor.textTertiary }
        return isInTune ? AppColor.accent : AppColor.brown
    }

    private var pitchMatchesActiveString: Bool {
        guard let pitch = engine.currentPitch, let string = pitch.closestGuitarString else { return false }
        return pitch.noteName == string.noteName && pitch.octave == string.octave
    }

    private var headstockStatusColor: Color {
        guard engine.currentPitch != nil else { return AppColor.textTertiary }
        return isInTune && pitchMatchesActiveString ? AppColor.accent : AppColor.brown
    }

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                header

                if engine.permissionState == .denied {
                    Spacer()
                    permissionDeniedContent
                    Spacer()
                } else if engine.failedToStart {
                    Spacer()
                    startFailedContent
                    Spacer()
                } else {
                    Text("En doğru sonuç için telleri tek tek çal")
                        .font(.akorio(12))
                        .foregroundColor(AppColor.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 8)

                    GeometryReader { geo in
                        let rawScale = min(geo.size.width / contentNaturalSize.width, geo.size.height / contentNaturalSize.height)
                        let scale = min(1.5, max(0.3, rawScale))
                        tunerContent(scale: scale)
                            .frame(width: geo.size.width, alignment: .top)
                    }
                }
            }
            .padding(.horizontal, 20)
            .onAppear {
                // Deferred a tick so starting the audio session (a real,
                // synchronous AVFoundation cost) doesn't block the tab-switch
                // transition's first frame and make it stutter.
                DispatchQueue.main.async { engine.start() }
            }
            .onDisappear { engine.stop() }
            .onChange(of: engine.lockedStrings) { oldValue, newValue in
                guard newValue.count > oldValue.count else { return }
                if newValue.count == GuitarString.allCases.count {
                    AkorioHaptics.success(enabled: viewModel.settings.hapticEnabled)
                    showAllTunedOverlay = true
                } else {
                    AkorioHaptics.impact(enabled: viewModel.settings.hapticEnabled)
                }
            }

            if showAllTunedOverlay {
                allTunedOverlay
                    .transition(.opacity)
            }
        }
        .akorioAnimation(.spring(response: 0.35, dampingFraction: 0.8), value: showAllTunedOverlay)
    }

    // MARK: - All strings tuned overlay
    private var allTunedOverlay: some View {
        ZStack {
            Color.black.opacity(0.4)
                .ignoresSafeArea()
                .onTapGesture { showAllTunedOverlay = false }

            VStack(spacing: 20) {
                VStack(spacing: 6) {
                    Image(systemName: "tuningfork")
                        .font(.akorio(40, .medium))
                        .foregroundColor(AppColor.accent)
                        .padding(.bottom, 4)
                        .accessibilityHidden(true)

                    Text("Harika!")
                        .font(.akorio(26, .bold))
                        .foregroundColor(AppColor.textPrimary)
                    Text("Gitarının akordu tamamlandı.")
                        .font(.akorio(14))
                        .foregroundColor(AppColor.textSecondary)
                        .multilineTextAlignment(.center)
                }

                VStack(spacing: 10) {
                    if viewModel.hasLastPracticeSession {
                        Button {
                            showAllTunedOverlay = false
                            viewModel.router.goHome()
                            viewModel.continueLastPractice()
                        } label: {
                            Text("Son Pratik Seansına Devam Et")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(AppPrimaryButtonStyle())
                    }

                    Button {
                        showAllTunedOverlay = false
                        viewModel.router.goHome()
                    } label: {
                        Text("Akor Seç")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(AppSecondaryButtonStyle())

                    Button("Kapat") { showAllTunedOverlay = false }
                        .font(.akorio(13, .semibold))
                        .foregroundColor(AppColor.accentText)
                        .frame(minHeight: 44)
                }
            }
            .frame(maxWidth: 320)
            .appCard(padding: 24)
            .padding(.horizontal, 32)
            .scaleEffect(showAllTunedOverlay ? 1 : 0.9)
        }
    }

    // MARK: - Header
    private var header: some View {
        HStack(spacing: 12) {
            if let onBack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                }
                .buttonStyle(AppIconButtonStyle())
                .accessibilityLabel("Geri")
            }

            HStack(alignment: .top, spacing: AppSpacing.xs) {
                Capsule()
                    .fill(AppColor.accent)
                    .frame(width: 4)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Akort Aleti")
                        .font(.akorio(28, .bold))
                        .foregroundColor(AppColor.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text("Standart Akort · 440Hz")
                        .font(.akorio(13))
                        .foregroundColor(AppColor.textSecondary)
                }
            }
            .fixedSize(horizontal: false, vertical: true)

            Spacer()

            Button {
                engine.lockedStrings.removeAll()
            } label: {
                Image(systemName: "arrow.counterclockwise")
            }
            .buttonStyle(AppIconButtonStyle())
            .disabled(engine.lockedStrings.isEmpty)
            .opacity(engine.lockedStrings.isEmpty ? 0.4 : 1)
            .accessibilityLabel("Yeniden Başla")
        }
        .padding(.top, 20)
    }

    // MARK: - Main content
    private let contentNaturalSize = CGSize(width: 350, height: 702)

    private func tunerContent(scale: CGFloat) -> some View {
        VStack(spacing: 0) {
            TunerGaugeView(pitch: engine.currentPitch, isInTune: isInTune, statusColor: statusColor, scale: scale)
                .padding(.top, 40 * scale)

            noteReadout(scale: scale)
                .padding(.top, 16 * scale)

            Spacer(minLength: 20 * scale)

            GuitarHeadstockView(
                activeString: engine.currentPitch?.closestGuitarString,
                statusColor: headstockStatusColor,
                lockedStrings: engine.lockedStrings,
                scale: scale
            )
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Note readout
    private func noteReadout(scale: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(statusColor.opacity(0.4))
                .frame(width: 120 * scale, height: 120 * scale)
                .blur(radius: 36)
                .opacity(isInTune ? 1 : 0)

            VStack(spacing: 2) {
                HStack(alignment: .top, spacing: 2) {
                    Text(engine.currentPitch?.noteName ?? "–")
                        .font(.akorioFixed(40 * scale, .bold))
                        .foregroundColor(AppColor.textPrimary)
                        .contentTransition(.numericText())

                    if let octave = engine.currentPitch?.octave {
                        Text("\(octave)")
                            .font(.akorioFixed(15 * scale, .semibold))
                            .foregroundColor(AppColor.textSecondary)
                            .padding(.top, 6 * scale)
                    }
                }
                .akorioAnimation(.spring(response: 0.2, dampingFraction: 1.0), value: engine.currentPitch?.noteName)

                Text(engine.currentPitch.map { String(format: "%.1f Hz", $0.frequency) } ?? "—")
                    .font(.akorioFixed(12 * scale))
                    .foregroundColor(AppColor.textSecondary)
            }
        }
        .akorioAnimation(.spring(response: 0.25, dampingFraction: 1.0), value: isInTune)
    }

    // MARK: - Start failed
    private var startFailedContent: some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.akorio(32))
                .foregroundColor(AppColor.accent)
                .accessibilityHidden(true)
            Text("Mikrofon başlatılamadı.")
                .font(.akorio(14))
                .foregroundColor(AppColor.textSecondary)
                .multilineTextAlignment(.center)
            Button("Tekrar Dene") { engine.start() }
                .buttonStyle(AppSecondaryButtonStyle())
        }
        .padding(.horizontal, 24)
    }

    // MARK: - Permission denied
    private var permissionDeniedContent: some View {
        VStack(spacing: 12) {
            Image(systemName: "mic.slash")
                .font(.akorio(32))
                .foregroundColor(AppColor.accent)
                .accessibilityHidden(true)
            Text("Akort aleti mikrofon erişimi gerektiriyor.")
                .font(.akorio(14))
                .foregroundColor(AppColor.textSecondary)
                .multilineTextAlignment(.center)
            Button("Ayarlara Git") {
                guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                UIApplication.shared.open(url)
            }
            .buttonStyle(AppSecondaryButtonStyle())
            .padding(.top, 4)
        }
        .padding(.horizontal, 24)
    }
}

#Preview {
    ZStack {
        AppBackground()
        TunerView(viewModel: AppViewModel())
    }
}
