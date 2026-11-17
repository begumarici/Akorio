//
//  SettingsView.swift
//  Akorio
//
//  Created by Begüm Arıcı on 26.07.2026.
//

import SwiftUI
import UIKit

struct SettingsView: View {
    let viewModel: AppViewModel

    @State private var showMailCompose = false

    private var settings: SettingsStore { viewModel.settings }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header
                metronomeSection
                defaultPracticeSection
                aboutSection
            }
            .padding(20)
            .akorioContentWidth()
        }
        .scrollBounceBehavior(.basedOnSize, axes: [.vertical, .horizontal])
        .akorioIntegralWidth()
        .sheet(isPresented: $showMailCompose) {
            MailComposeView(
                recipient: "aricibegum@gmail.com",
                subject: String(localized: "Akorio Geri Bildirim")
            )
            .ignoresSafeArea()
        }
    }

    // MARK: - Header
    private var header: some View {
        AppNavHeader(title: String(localized: "Ayarlar")) {
            viewModel.router.goBack()
        }
    }

    // MARK: - Metronome
    private var metronomeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("METRONOM").sectionHeaderStyle()

            VStack(spacing: 0) {
                soundPicker

                divider

                Toggle(isOn: Binding(get: { settings.hapticEnabled }, set: { _ in settings.toggleHaptic() })) {
                    Text("Haptik geri bildirim")
                        .font(.akorio(14))
                        .foregroundColor(AppColor.textPrimary)
                }
                .tint(AppColor.accent)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .frame(minHeight: 52)
            }
            .appCard(padding: 0, radius: AppRadius.medium)
        }
    }

    /// The system menu replaces the hand-built drop-down: it positions itself,
    /// closes on outside taps and works with VoiceOver.
    private var soundPicker: some View {
        Menu {
            Picker(
                "Metronom sesi",
                selection: Binding(
                    get: { settings.metronomeSound },
                    set: { settings.selectMetronomeSound($0) }
                )
            ) {
                ForEach(MetronomeSound.allCases, id: \.self) { sound in
                    Text(sound.label).tag(sound)
                }
            }
        } label: {
            HStack {
                Text("Metronom sesi")
                    .foregroundColor(AppColor.textPrimary)
                Spacer()
                Text(settings.metronomeSound.label)
                    .foregroundColor(AppColor.accentText)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.akorio(10, .semibold))
                    .foregroundColor(AppColor.textTertiary)
            }
            .font(.akorio(14))
            .padding(.horizontal, 14)
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
    }

    // MARK: - Default practice settings
    private var defaultPracticeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("VARSAYILAN PRATİK AYARLARI").sectionHeaderStyle()

            VStack(spacing: 0) {
                PracticePlanWheelRow(
                    title: String(localized: "BPM"),
                    value: settings.defaultBpm,
                    range: PracticeConfiguration.bpmRange,
                    hapticEnabled: settings.hapticEnabled,
                    onChange: { settings.changeDefaultBpm(by: $0 - settings.defaultBpm) }
                )

                divider

                PracticePlanWheelRow(
                    title: String(localized: "Vuruş/Akor"),
                    value: settings.defaultBeatsPerChord,
                    range: PracticeConfiguration.beatsPerChordRange,
                    hapticEnabled: settings.hapticEnabled,
                    onChange: { settings.changeDefaultBeatsPerChord(by: $0 - settings.defaultBeatsPerChord) }
                )
            }
            .appCard(padding: 0, radius: AppRadius.medium)

            Text("Yeni bir pratik oturumu bu değerlerle başlar.")
                .font(.akorio(12))
                .foregroundColor(AppColor.textSecondary)
        }
    }

    // MARK: - About
    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("HAKKINDA").sectionHeaderStyle()

            VStack(spacing: 0) {
                aboutRow("Versiyon") {
                    Text(appVersionDisplayString).foregroundColor(AppColor.textSecondary)
                }

                divider

                Button {
                    guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                    UIApplication.shared.open(url)
                } label: {
                    aboutRow("Dil") {
                        Text(currentLanguageDisplayName).foregroundColor(AppColor.textSecondary)
                        chevron
                    }
                }
                .buttonStyle(.plain)

                divider

                feedbackRow

                divider

                Button {
                    viewModel.session.reviewRequestWasHandled()
                    guard let url = URL(
                        string: "https://apps.apple.com/app/id6794922746?action=write-review"
                    ) else { return }
                    UIApplication.shared.open(url)
                } label: {
                    aboutRow("Akorio'yu Değerlendir") { chevron }
                }
                .buttonStyle(.plain)

                divider

                Link(destination: URL(string: "https://begumarici.github.io/akorio-privacy-policy")!) {
                    aboutRow("Gizlilik Politikası") { chevron }
                }
            }
            .appCard(padding: 0, radius: AppRadius.medium)
        }
    }

    private var divider: some View {
        Rectangle()
            .fill(AppColor.stroke)
            .frame(height: 1)
    }

    private var chevron: some View {
        Image(systemName: "chevron.right")
            .font(.akorio(11, .semibold))
            .foregroundColor(AppColor.textTertiary)
            .accessibilityHidden(true)
    }

    /// One row of the About list: a title on the left and whatever trailing
    /// content (a value, a chevron) on the right.
    private func aboutRow<Trailing: View>(
        _ title: LocalizedStringKey,
        @ViewBuilder trailing: () -> Trailing
    ) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .foregroundColor(AppColor.textPrimary)
            Spacer()
            trailing()
        }
        .font(.akorio(14))
        .padding(.horizontal, 14)
        .frame(minHeight: 52)
        .contentShape(Rectangle())
    }

    private var feedbackRow: some View {
        Group {
            if MailComposeView.canSend {
                Button {
                    showMailCompose = true
                } label: {
                    aboutRow("Geri bildirim gönder") { chevron }
                }
                .buttonStyle(.plain)
            } else {
                let subject = String(localized: "Akorio Geri Bildirim")
                    .addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "Akorio"
                Link(destination: URL(string: "mailto:aricibegum@gmail.com?subject=\(subject)")!) {
                    aboutRow("Geri bildirim gönder") { chevron }
                }
            }
        }
    }

    private var currentLanguageDisplayName: String {
        guard let code = Locale.current.language.languageCode?.identifier else { return "" }
        return Locale.current.localizedString(forLanguageCode: code)?.capitalized ?? ""
    }

    private var appVersionDisplayString: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    }
}

private extension Text {
    func sectionHeaderStyle() -> some View {
        self
            .font(.akorio(11, .semibold))
            .tracking(0.6)
            .foregroundColor(AppColor.textSecondary)
    }
}

#Preview {
    ZStack {
        AppBackground()
        SettingsView(viewModel: AppViewModel())
    }
}
