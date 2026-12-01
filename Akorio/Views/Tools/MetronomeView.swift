//
//  MetronomeView.swift
//  Akorio
//

import SwiftUI

/// Standalone metronome: tempo wheel, beats per bar, click sound.
struct MetronomeView: View {
    let viewModel: AppViewModel

    @Environment(\.scenePhase) private var scenePhase
    @State private var metronome = ClickMetronome()

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                AppNavHeader(title: String(localized: "Metronom")) {
                    viewModel.router.goBack()
                }
                Text("Ritmini geliştirmek için sabit tempo ile pratik yap.")
                    .font(.akorio(14, .regular))
                    .foregroundColor(AppColor.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .akorioContentWidth()

            tempoReadout
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .akorioContentWidth()

            MetronomeFigure(metronome: metronome)
                .frame(minHeight: 150, maxHeight: .infinity)
                .padding(.horizontal, 20)
                .akorioContentWidth()

            VStack(spacing: 0) {
                beatsPerBarRow
                Divider().overlay(AppColor.stroke)
                soundRow
            }
            .appCard(padding: 0)
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .akorioContentWidth()

            playButton
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 12)
                .akorioContentWidth()
        }
        .onAppear {
            metronome.hapticEnabled = viewModel.settings.hapticEnabled
            metronome.sound = viewModel.settings.metronomeSound
        }
        .onChange(of: metronome.isPlaying) { _, isPlaying in
            UIApplication.shared.isIdleTimerDisabled = isPlaying
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { metronome.stop() }
        }
        .onDisappear {
            metronome.stop()
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }

    // MARK: - Tempo
    private var tempoReadout: some View {
        VStack(spacing: 6) {
            AppWheelPicker(
                value: metronome.bpm,
                range: ClickMetronome.bpmRange,
                title: "BPM",
                hapticEnabled: viewModel.settings.hapticEnabled,
                itemWidth: 104,
                itemHeight: 84,
                selectedFontSize: 52,
                fontSize: 24,
                onChange: { metronome.setBPM($0) }
            )

            Text("BPM · \(metronome.tempoName)")
                .font(.akorio(14, .semibold))
                .foregroundColor(AppColor.accentText)
        }
    }

    // MARK: - Beats per bar
    private var beatsPerBarRow: some View {
        HStack {
            Image(systemName: "music.note")
                .foregroundColor(AppColor.accentText)
                .frame(width: 24)
            Text("ÖLÇÜ").sectionHeaderStyle()
            Spacer()
            Menu {
                ForEach(Array(ClickMetronome.beatsPerBarRange), id: \.self) { beats in
                    Button("\(beats)/4") { metronome.beatsPerBar = beats }
                }
            } label: {
                menuLabel("\(metronome.beatsPerBar)/4")
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 56)
    }

    // MARK: - Sound
    private var soundRow: some View {
        HStack {
            Image(systemName: "music.quarternote.3")
                .foregroundColor(AppColor.accentText)
                .frame(width: 24)
            Text("VURUŞ SESİ").sectionHeaderStyle()
            Spacer()
            Menu {
                ForEach(MetronomeSound.allCases, id: \.self) { sound in
                    Button(sound.label) { metronome.sound = sound }
                }
            } label: {
                menuLabel(metronome.sound.label)
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 56)
    }

    private func menuLabel(_ text: String) -> some View {
        HStack(spacing: 8) {
            Text(text)
                .font(.akorio(15, .semibold))
            Image(systemName: "chevron.down")
                .font(.system(size: 12, weight: .semibold))
        }
        .foregroundColor(AppColor.textPrimary)
        .padding(.horizontal, 16)
        .frame(height: 36)
        .background(Capsule().fill(AppColor.surface))
        .shadow(color: AppColor.brown.opacity(0.08), radius: 6, y: 2)
    }

    // MARK: - Play
    private var playButton: some View {
        Button {
            metronome.toggle()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: metronome.isPlaying ? "stop.fill" : "play.fill")
                Text(metronome.isPlaying ? "Durdur" : "Başlat")
            }
        }
        .buttonStyle(AppPrimaryButtonStyle())
    }
}

#Preview {
    ZStack {
        AppBackground()
        MetronomeView(viewModel: AppViewModel())
    }
}
