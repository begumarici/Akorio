//
//  PracticeView.swift
//  Akorio
//
//  Created by Begüm Arıcı on 26.07.2026.
//

import SwiftUI

/// How the chord card shows the music. Swipe the card or use the arrows.
private enum ChordDisplayMode: Int, CaseIterable {
    case single   // current chord with its diagram
    case pair     // current and next chord side by side
    case textOnly // just the chord name, as large as possible
}

struct PracticeView: View {
    @Bindable var viewModel: AppViewModel
    @State private var isPracticePlanPresented = false
    @State private var isSaveDialogOpen = false
    @State private var saveNameInput = ""
    @AppStorage("practiceChordDisplayMode") private var displayModeRaw = ChordDisplayMode.single.rawValue

    private var session: PracticeSessionController { viewModel.session }

    private var displayMode: ChordDisplayMode {
        ChordDisplayMode(rawValue: displayModeRaw) ?? .single
    }

    /// A session is under way (playing or paused).
    private var isRunning: Bool { session.isPlaying || session.isPaused }

    /// The screen must not dim or lock mid-practice: the metronome stops when
    /// the app leaves the foreground.
    private var keepsScreenAwake: Bool { isRunning || session.isCountingIn }

    /// Before starting there is no "current" chord yet, so the card previews
    /// the first two of the set.
    private var currentChordLabel: String {
        if !session.currentChordLabel.isEmpty { return session.currentChordLabel }
        return viewModel.chords.first?.label ?? "—"
    }

    private var upcomingChordLabel: String {
        if !session.nextChordLabel.isEmpty { return session.nextChordLabel }
        if !isRunning, viewModel.chords.count > 1 { return viewModel.chords[1].label }
        return viewModel.chords.first?.label ?? "—"
    }

    var body: some View {
        VStack(spacing: 16) {
            AppNavHeader(title: String(localized: "Pratik")) {
                session.requestExit()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // Two alerts on one view don't both present, so the exit alert
            // lives on the header and the save alert on the screen itself.
            .alert(
                "Pratikten çıkmak istiyor musun?",
                isPresented: Bindable(session).showExitAlert
            ) {
                Button("Vazgeç", role: .cancel) {
                    session.cancelExit()
                }
                Button("Pratikten Çık", role: .destructive) {
                    session.confirmExit()
                }
            } message: {
                Text("Mevcut pratik seansı sona erecek.")
            }

            statChips

            chordCard

            // Tempo and options live behind this row, and only while stopped
            // or paused, so the playing screen shows nothing but the music.
            if !session.isPlaying && !session.isCountingIn {
                optionsRow
            }

            controls
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 16)
        .akorioContentWidth()
        .alert("Akor Setini Kaydet", isPresented: $isSaveDialogOpen) {
            TextField("Set adı", text: $saveNameInput)
            Button("Kaydet") { viewModel.saveCurrentSet(named: saveNameInput) }
            Button("Vazgeç", role: .cancel) {}
        }
        .sheet(isPresented: $isPracticePlanPresented) {
            PracticePlanSheet(viewModel: viewModel)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = keepsScreenAwake
        }
        .onChange(of: keepsScreenAwake) { _, awake in
            UIApplication.shared.isIdleTimerDisabled = awake
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            session.metronome.stop()
            viewModel.persistLastPracticeSession()
        }
    }

    // MARK: - Chips
    private var statChips: some View {
        HStack(spacing: 10) {
            StatChip(
                icon: "music.note.list",
                title: "Akor",
                value: "\(viewModel.chords.count)"
            )

            TimelineView(
                .animation(minimumInterval: 0.1, paused: !session.isPlaying)
            ) { _ in
                StatChip(
                    icon: "timer",
                    title: session.remainingSeconds != nil ? "Kalan süre" : "Süre",
                    value: formattedSessionTime
                )
            }

            saveButton
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var saveButton: some View {
        Button {
            saveNameInput = viewModel.savedSets.suggestedName()
            isSaveDialogOpen = true
        } label: {
            Image(systemName: "bookmark")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(AppColor.accent)
                .frame(width: 52)
                .frame(maxHeight: .infinity)
                .appCard(padding: 0, radius: AppRadius.medium)
        }
        .buttonStyle(AppPressableCardStyle())
        .accessibilityLabel("Kaydet")
    }

    private var formattedSessionTime: String {
        let seconds = session.remainingSeconds ?? session.elapsedSeconds
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    // MARK: - Chord card
    private var chordCard: some View {
        VStack(spacing: 10) {
            HStack(spacing: 4) {
                arrowButton(systemName: "chevron.left", step: -1)

                GeometryReader { geo in
                    let scale = min(1.4, max(0.5, geo.size.height / 300))
                    TabView(selection: modeSelection) {
                        ForEach(ChordDisplayMode.allCases, id: \.rawValue) { mode in
                            cardContent(for: mode, scale: scale)
                                .frame(width: geo.size.width, height: geo.size.height)
                                .tag(mode.rawValue)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                }

                arrowButton(systemName: "chevron.right", step: 1)
            }

            // One beat indicator for all three displays: it stays put while
            // the pages swipe underneath it.
            beatBars

            pageDots
                .padding(.top, 6)
        }
        .padding(.vertical, AppSpacing.sm)
        .padding(.horizontal, AppSpacing.xs)
        .frame(maxHeight: .infinity)
        .appCard(padding: 0, radius: AppRadius.large)
    }

    private var modeSelection: Binding<Int> {
        Binding(get: { displayModeRaw }, set: { displayModeRaw = $0 })
    }

    private func arrowButton(systemName: String, step: Int) -> some View {
        let count = ChordDisplayMode.allCases.count
        return Button {
            withAnimation(.easeInOut(duration: 0.25)) {
                displayModeRaw = (displayModeRaw + step + count) % count
            }
        } label: {
            Image(systemName: systemName)
                .font(.akorio(16, .semibold))
                .foregroundColor(AppColor.textTertiary)
                .frame(width: 32, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHidden(true)
    }

    private var pageDots: some View {
        HStack(spacing: 8) {
            ForEach(ChordDisplayMode.allCases, id: \.rawValue) { mode in
                Circle()
                    .fill(mode == displayMode ? AppColor.accent : AppColor.track)
                    .frame(width: 8, height: 8)
            }
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func cardContent(for mode: ChordDisplayMode, scale: CGFloat) -> some View {
        if session.isCountingIn {
            countIn(scale: scale)
        } else {
            switch mode {
            case .single: singleChord(scale: scale)
            case .pair: pairOfChords(scale: scale)
            case .textOnly: textOnlyChord(scale: scale)
            }
        }
    }

    private func countIn(scale: CGFloat) -> some View {
        VStack(spacing: 14 * scale) {
            Text("BAŞLIYOR")
                .font(.akorio(13, .semibold))
                .tracking(1)
                .foregroundColor(AppColor.accentText)
            Text("\(session.countInBeatsLeft)")
                .font(.akorio(96 * scale, .bold))
                .foregroundColor(AppColor.accent)
            nextChordPill
        }
    }

    private func singleChord(scale: CGFloat) -> some View {
        VStack(spacing: 12 * scale) {
            Text(currentChordLabel)
                .font(.akorio(44 * scale, .bold))
                .foregroundColor(AppColor.textPrimary)

            ChordDiagramView(shape: ChordShapeLibrary.shape(for: currentChordLabel), scale: 1.3 * scale)

            nextChordPill
        }
    }

    private func pairOfChords(scale: CGFloat) -> some View {
        VStack(spacing: 12 * scale) {
            HStack(spacing: 6) {
                chordColumn(title: "Mevcut Akor", label: currentChordLabel, isCurrent: true, scale: scale * 1.1)

                Image(systemName: "chevron.right.2")
                    .font(.akorio(16, .bold))
                    .foregroundColor(AppColor.accent)
                    .accessibilityHidden(true)

                chordColumn(title: "Sonraki Akor", label: upcomingChordLabel, isCurrent: false, scale: scale * 0.85)
            }

        }
        .padding(.horizontal, 4)
    }

    private func chordColumn(title: LocalizedStringKey, label: String, isCurrent: Bool, scale: CGFloat) -> some View {
        VStack(spacing: 8 * scale) {
            Text(title)
                .font(.akorio(11, .semibold))
                .foregroundColor(isCurrent ? AppColor.textOnAccent : AppColor.textSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Capsule().fill(isCurrent ? AnyShapeStyle(AppGradient.accent) : AnyShapeStyle(AppColor.track)))

            Text(label)
                .font(.akorio(30 * scale, .bold))
                .foregroundColor(AppColor.textPrimary)

            ChordDiagramView(shape: ChordShapeLibrary.shape(for: label), scale: 0.85 * scale)
        }
        .padding(.vertical, 10 * scale)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.medium)
                .fill(isCurrent ? AppColor.accentSoft : AppColor.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.medium)
                .stroke(isCurrent ? AppColor.accent : AppColor.stroke, lineWidth: isCurrent ? 2 : 1)
        )
    }

    private func textOnlyChord(scale: CGFloat) -> some View {
        VStack(spacing: 16 * scale) {
            Text(currentChordLabel)
                .font(.akorio(120 * scale, .bold))
                .foregroundColor(AppColor.textPrimary)
                .minimumScaleFactor(0.5)
                .lineLimit(1)

            nextChordPill
        }
        .padding(.horizontal, 8)
    }

    private var nextChordPill: some View {
        Text(String(format: String(localized: "Sıradaki: %@"), upcomingChordLabel))
            .font(.akorio(15, .semibold))
            .foregroundColor(AppColor.accentText)
            .padding(.horizontal, 16)
            .frame(minHeight: 36)
            .background(Capsule().fill(AppColor.accentSoft))
    }

    private var beatBars: some View {
        HStack(spacing: 6) {
            ForEach(0..<max(viewModel.practice.beatsPerChord, 1), id: \.self) { index in
                Capsule()
                    .fill(isRunning && index == session.beatInCurrentChord ? AppColor.accent : AppColor.track)
                    .frame(width: 24, height: 8)
            }
        }
        .accessibilityHidden(true)
    }

    // MARK: - Options
    private var optionsRow: some View {
        Button {
            isPracticePlanPresented = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "slider.horizontal.3")
                    .foregroundColor(AppColor.accent)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Pratik seçenekleri")
                        .font(.akorio(14, .semibold))
                        .foregroundColor(AppColor.textPrimary)
                    Text("\(viewModel.practice.bpm) BPM · \(viewModel.practice.durationGoal.title)")
                        .font(.akorio(12))
                        .foregroundColor(AppColor.textSecondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.akorio(11, .semibold))
                    .foregroundColor(AppColor.textTertiary)
            }
            .frame(minHeight: 36)
            .appCard(padding: AppSpacing.sm, radius: AppRadius.medium)
        }
        .buttonStyle(AppPressableCardStyle())
    }

    // MARK: - Controls
    /// Repeat toggle | start / stop | save (finish while paused).
    private var controls: some View {
        HStack {
            sideButton(
                systemName: "repeat",
                label: "Aynı akoru art arda getirme",
                showsDot: viewModel.practice.preventBackToBackRepeat
            ) {
                viewModel.updatePractice { $0.preventBackToBackRepeat.toggle() }
            }

            Spacer()

            mainButton

            Spacer()

            if session.isPaused {
                sideButton(systemName: "checkmark", label: "Bitir") {
                    session.finish()
                }
            } else {
                // Keeps the start button centred.
                Color.clear.frame(width: 56, height: 56)
            }
        }
    }

    private var mainButton: some View {
        Button {
            if session.isPaused {
                session.resume()
            } else {
                session.togglePlay()
            }
        } label: {
            Image(systemName: session.isPlaying ? "stop.fill" : "play.fill")
                .font(.system(size: 30, weight: .bold))
                .foregroundColor(AppColor.textOnAccent)
                .frame(width: 76, height: 76)
                .background(Circle().fill(AppGradient.accent))
                .shadow(color: AppColor.accent.opacity(0.35), radius: 12, y: 6)
        }
        .buttonStyle(AppPressableCardStyle())
        .accessibilityLabel(
            session.isPlaying ? "Durdur" : (session.isPaused ? "Devam Et" : "Başlat")
        )
    }

    private func sideButton(
        systemName: String,
        label: LocalizedStringKey,
        showsDot: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(AppColor.accent)
                .frame(width: 56, height: 56)
                .background(
                    RoundedRectangle(cornerRadius: AppRadius.medium)
                        .fill(AppColor.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: AppRadius.medium)
                                .stroke(AppColor.stroke, lineWidth: 1)
                        )
                        .shadow(color: AppColor.brown.opacity(0.10), radius: 8, y: 3)
                )
                // Like Spotify's shuffle/repeat: the icon stays as it is and a
                // dot underneath shows that the option is on.
                .overlay(alignment: .bottom) {
                    if showsDot {
                        Circle()
                            .fill(AppColor.accent)
                            .frame(width: 5, height: 5)
                            .padding(.bottom, 7)
                    }
                }
        }
        .buttonStyle(AppPressableCardStyle())
        .accessibilityLabel(label)
        .accessibilityAddTraits(showsDot ? .isSelected : [])
    }
}

private struct StatChip: View {
    let icon: String
    let title: LocalizedStringKey
    let value: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.akorio(18, .semibold))
                .foregroundColor(AppColor.accent)

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.akorio(11))
                    .foregroundColor(AppColor.textSecondary)
                Text(value)
                    .font(.akorio(16, .bold))
                    .foregroundColor(AppColor.textPrimary)
                    .monospacedDigit()
            }
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .appCard(padding: AppSpacing.sm, radius: AppRadius.medium)
        .accessibilityElement(children: .combine)
    }
}

private struct PracticePlanSheet: View {
    @Bindable var viewModel: AppViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            AppBackground()

            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text("Pratik seçenekleri")
                        .font(.akorio(AppTypography.Size.title, .bold))
                        .foregroundColor(AppColor.textPrimary)

                    Spacer()

                    Button("Bitti") { dismiss() }
                        .font(.akorio(AppTypography.Size.headline, .semibold))
                        .foregroundColor(AppColor.accentText)
                        .frame(minWidth: 44, minHeight: 44)
                }

                ScrollView {
                    PracticePlanControls(viewModel: viewModel)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .padding(20)
            .akorioContentWidth()
        }
    }
}

#Preview {
    ZStack {
        AppBackground()
        PracticeView(viewModel: AppViewModel())
    }
}
