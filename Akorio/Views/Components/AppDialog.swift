//
//  AppDialog.swift
//  Akorio
//

import SwiftUI

// MARK: - Model

struct AppDialogTextField {
    let placeholder: String
    var initialText = ""
}

struct AppDialogAction {
    enum Role {
        /// The main, safe choice.
        case primary
        /// An action that removes or ends something.
        case destructive
        /// Backs out. Also what tapping outside the card does.
        case cancel
    }

    let title: String
    var role: Role = .primary
    /// Receives the text field's content (empty when the dialog has none).
    var handler: (String) -> Void = { _ in }
}

struct AppDialog {
    enum Tone {
        case accent
        case danger
    }

    let icon: String
    var tone: Tone = .accent
    let title: String
    var message: String?
    var bullets: [String] = []
    var textField: AppDialogTextField?
    let actions: [AppDialogAction]
}

/// Owns the dialog that is currently showing. One lives at the top of the
/// app, so a dialog covers everything, tab bar included.
@MainActor
@Observable
final class AppDialogCenter {
    private(set) var current: AppDialog?
    var input = ""

    func present(_ dialog: AppDialog) {
        input = dialog.textField?.initialText ?? ""
        current = dialog
    }

    func perform(_ action: AppDialogAction) {
        let text = input
        current = nil
        action.handler(text)
    }

    /// Tapping outside the card or VoiceOver's escape gesture.
    func cancel() {
        guard let dialog = current else { return }
        if let cancelAction = dialog.actions.first(where: { $0.role == .cancel }) {
            perform(cancelAction)
        } else {
            current = nil
        }
    }
}

// MARK: - Host

/// Draws the current dialog over the whole app: a dimmed backdrop and a
/// card in the app's own style, instead of the system alert.
struct AppDialogHost: View {
    @Bindable var center: AppDialogCenter
    @FocusState private var isTextFieldFocused: Bool

    var body: some View {
        ZStack {
            if let dialog = center.current {
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                    .onTapGesture { center.cancel() }
                    .accessibilityHidden(true)
                    .transition(.opacity)

                card(for: dialog)
                    .padding(.horizontal, 32)
                    .transition(.scale(scale: 0.92).combined(with: .opacity))
            }
        }
        .akorioAnimation(.spring(response: 0.3, dampingFraction: 0.85), value: center.current != nil)
    }

    private func card(for dialog: AppDialog) -> some View {
        VStack(spacing: 16) {
            VStack(spacing: 10) {
                Image(systemName: dialog.icon)
                    .font(.akorio(24, .semibold))
                    .foregroundColor(dialog.tone == .danger ? AppColor.danger : AppColor.accent)
                    .frame(width: 56, height: 56)
                    .background(
                        Circle().fill(dialog.tone == .danger ? AppColor.danger.opacity(0.12) : AppColor.accentSoft)
                    )
                    .accessibilityHidden(true)

                Text(dialog.title)
                    .font(.akorio(20, .bold))
                    .foregroundColor(AppColor.textPrimary)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)

                if let message = dialog.message {
                    Text(message)
                        .font(.akorio(14))
                        .foregroundColor(AppColor.textSecondary)
                        .multilineTextAlignment(.center)
                }
            }

            if !dialog.bullets.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(dialog.bullets, id: \.self) { bullet in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Circle()
                                .fill(AppColor.accent)
                                .frame(width: 6, height: 6)
                                .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 1 }
                                .accessibilityHidden(true)
                            Text(bullet)
                                .font(.akorio(14))
                                .foregroundColor(AppColor.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            if let textField = dialog.textField {
                TextField(textField.placeholder, text: $center.input)
                    .font(.akorio(16, .medium))
                    .foregroundColor(AppColor.textPrimary)
                    .focused($isTextFieldFocused)
                    .submitLabel(.done)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 48)
                    .background(
                        RoundedRectangle(cornerRadius: AppRadius.small)
                            .fill(AppColor.background)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: AppRadius.small)
                            .stroke(AppColor.accent, lineWidth: 2)
                    )
                    .onAppear { isTextFieldFocused = true }
            }

            VStack(spacing: 10) {
                ForEach(Array(buttonOrder(for: dialog).enumerated()), id: \.offset) { _, action in
                    Button(action.title) { center.perform(action) }
                        .buttonStyle(AppDialogButtonStyle(role: action.role))
                }
            }
        }
        .frame(maxWidth: 320)
        .appCard(padding: 24)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { center.cancel() }
    }

    /// The choice that does something first, the way out last.
    private func buttonOrder(for dialog: AppDialog) -> [AppDialogAction] {
        dialog.actions.filter { $0.role != .cancel } + dialog.actions.filter { $0.role == .cancel }
    }
}

private struct AppDialogButtonStyle: ButtonStyle {
    let role: AppDialogAction.Role

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.akorio(AppTypography.Size.headline, .semibold))
            .foregroundColor(foreground)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(background(isPressed: configuration.isPressed))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }

    private var foreground: Color {
        switch role {
        case .primary, .destructive: AppColor.textOnAccent
        case .cancel: AppColor.accentText
        }
    }

    @ViewBuilder
    private func background(isPressed: Bool) -> some View {
        switch role {
        case .primary:
            Capsule().fill(AppGradient.accent).opacity(isPressed ? 0.85 : 1)
        case .destructive:
            Capsule().fill(AppColor.danger).opacity(isPressed ? 0.85 : 1)
        case .cancel:
            Capsule()
                .fill(isPressed ? AppColor.accentSoft : AppColor.surface)
                .shadow(color: AppColor.brown.opacity(0.08), radius: 8, y: 3)
        }
    }
}

// MARK: - One-time tips

extension View {
    /// Shows `dialog` the first time this screen opens, then never by itself again.
    func appTip(_ tip: AppTip, settings: SettingsStore, dialogs: AppDialogCenter, dialog: @escaping () -> AppDialog) -> some View {
        task {
            guard !settings.seenTips.contains(tip) else { return }
            // Wait for the push animation so the popup doesn't appear over the previous screen.
            guard (try? await Task.sleep(for: .milliseconds(350))) != nil else { return }
            settings.markTipSeen(tip)
            dialogs.present(dialog())
        }
    }
}
