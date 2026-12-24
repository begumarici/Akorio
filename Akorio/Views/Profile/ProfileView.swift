//
//  ProfileView.swift
//  Akorio
//

import PhotosUI
import SwiftData
import SwiftUI

/// Root of the Profile tab. Everything here stays on the device; there is no account.
struct ProfileView: View {
    let viewModel: AppViewModel

    @Environment(AppDialogCenter.self) private var dialogs
    @Query private var sessions: [PracticeSession]
    @State private var pickedPhoto: PhotosPickerItem?
    @State private var isPhotoPickerPresented = false
    @State private var isGoalSheetPresented = false
    /// 0 is the current week, -1 the one before.
    @State private var weekOffset = 0

    private static let avatarSize: CGFloat = 92
    private static let storedPhotoSide: CGFloat = 400

    private var settings: SettingsStore { viewModel.settings }
    private var photo: UIImage? { settings.profilePhoto.flatMap(UIImage.init(data:)) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                header
                stats
                weekCard

                VStack(spacing: AppSpacing.sm) {
                    row(
                        icon: "target",
                        title: "Günlük hedef",
                        value: String(localized: "\(settings.dailyGoalMinutes) dk/gün")
                    ) { isGoalSheetPresented = true }
                    row(icon: "calendar", title: "Pratik geçmişi", action: viewModel.router.goToPracticeHistory)
                    row(icon: "gearshape", title: "Ayarlar", action: viewModel.router.goToSettings)
                }
            }
            .padding(AppSpacing.screenMargin)
            .akorioContentWidth()
        }
        .scrollBounceBehavior(.basedOnSize, axes: [.vertical, .horizontal])
        .akorioIntegralWidth()
        .photosPicker(isPresented: $isPhotoPickerPresented, selection: $pickedPhoto, matching: .images)
        .sheet(isPresented: $isGoalSheetPresented) {
            DailyGoalSheet(settings: settings)
                .presentationDetents([.height(260)])
                .presentationDragIndicator(.visible)
        }
        .onChange(of: pickedPhoto) { _, item in
            guard let item else { return }
            Task { await store(item) }
        }
    }

    private var header: some View {
        HStack(spacing: AppSpacing.md) {
            avatar

            VStack(alignment: .leading, spacing: 2) {
                nameButton
                Text(verbatim: journey)
                    .font(.akorio(14))
                    .foregroundColor(AppColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, AppSpacing.sm)
    }

    private var avatar: some View {
        Menu {
            Button("Fotoğraf seç", systemImage: "photo") { isPhotoPickerPresented = true }
            if settings.profilePhoto != nil {
                Button("Fotoğrafı kaldır", systemImage: "trash", role: .destructive) {
                    settings.selectProfilePhoto(nil)
                }
            }
        } label: {
            avatarImage
                .frame(width: Self.avatarSize, height: Self.avatarSize)
                .clipShape(Circle())
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: "pencil")
                        .font(.akorio(12, .bold))
                        .foregroundColor(AppColor.textOnAccent)
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(AppGradient.accent))
                        .accessibilityHidden(true)
                }
        }
        .accessibilityLabel(Text("Fotoğraf seç"))
    }

    private var stats: some View {
        let statistics = PracticeStatisticsCalculator.calculate(from: sessions)

        return HStack(spacing: AppSpacing.xs) {
            statCard(icon: "flame.fill", value: "\(statistics.currentStreak)", title: "Günlük seri")
            statCard(icon: "checkmark.circle.fill", value: "\(statistics.completedSessionCount)", title: "Seans")
            statCard(icon: "clock.fill", value: statistics.totalDurationText, title: "Toplam süre")
        }
    }

    private func statCard(icon: String, value: String, title: LocalizedStringKey) -> some View {
        VStack(spacing: AppSpacing.xxs) {
            Image(systemName: icon)
                .font(.akorio(18, .semibold))
                .foregroundColor(AppColor.accent)
                .accessibilityHidden(true)
            Text(verbatim: value)
                .font(.akorio(18, .bold))
                .foregroundColor(AppColor.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(title)
                .font(.akorio(12))
                .foregroundColor(AppColor.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .appCard(padding: AppSpacing.sm)
        .accessibilityElement(children: .combine)
    }

    private var weekCard: some View {
        let calendar = Calendar.autoupdatingCurrent
        let shown = calendar.date(byAdding: .weekOfYear, value: weekOffset, to: Date()) ?? Date()
        let week = PracticeJourney.week(of: sessions, now: shown, calendar: calendar)
        let firstPractice = sessions.map(\.completedAt).min()
        let hasEarlierWeek = firstPractice.map { first in week.first.map { first < $0.day } ?? false } ?? false

        return VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack(spacing: 0) {
                Text(verbatim: weekTitle(week.map(\.day)))
                    .font(.akorio(16, .semibold))
                    .foregroundColor(AppColor.textPrimary)

                Spacer(minLength: AppSpacing.xs)

                weekArrow("chevron.left", label: "Önceki hafta", enabled: hasEarlierWeek) { weekOffset -= 1 }
                weekArrow("chevron.right", label: "Sonraki hafta", enabled: weekOffset < 0) { weekOffset += 1 }
            }

            HStack(spacing: 0) {
                ForEach(week, id: \.day) { entry in
                    let isToday = calendar.isDateInToday(entry.day)

                    VStack(spacing: AppSpacing.xs) {
                        Circle()
                            .fill(entry.practiced ? AnyShapeStyle(AppGradient.accent) : AnyShapeStyle(AppColor.accentSoft))
                            .frame(width: 26, height: 26)
                        Text(entry.day.formatted(.dateTime.weekday(.abbreviated)))
                            .font(.akorio(12, isToday ? .bold : .regular))
                            .foregroundColor(isToday ? AppColor.textOnAccent : AppColor.textSecondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(isToday ? AnyShapeStyle(AppGradient.accent) : AnyShapeStyle(Color.clear)))
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(entry.day.formatted(.dateTime.weekday(.wide))))
                    .accessibilityValue(Text(entry.practiced ? "Pratik yapıldı" : "Pratik yok"))
                    .accessibilityAddTraits(isToday ? .isSelected : [])
                }
            }
        }
        .appCard(padding: AppSpacing.md)
    }

    private func weekTitle(_ days: [Date]) -> String {
        guard weekOffset != 0, let first = days.first, let last = days.last else {
            return String(localized: "Bu hafta")
        }
        return (first..<last).formatted(.interval.day().month(.abbreviated))
    }

    private func weekArrow(
        _ icon: String,
        label: LocalizedStringKey,
        enabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            AkorioHaptics.selection(enabled: settings.hapticEnabled)
            action()
        } label: {
            Image(systemName: icon)
                .font(.akorio(15, .semibold))
                .foregroundColor(enabled ? AppColor.accent : AppColor.textTertiary.opacity(0.4))
                .frame(width: 40, height: 32)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(Text(label))
    }

    private func row(
        icon: String,
        title: LocalizedStringKey,
        value: String? = nil,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: AppSpacing.sm) {
                Image(systemName: icon)
                    .font(.akorio(18, .semibold))
                    .foregroundColor(AppColor.accentText)
                    .frame(width: 44, height: 44)
                    .background(RoundedRectangle(cornerRadius: AppRadius.small).fill(AppColor.accentSoft))
                    .accessibilityHidden(true)

                Text(title)
                    .font(.akorio(16, .semibold))
                    .foregroundColor(AppColor.textPrimary)

                Spacer(minLength: AppSpacing.xs)

                if let value {
                    Text(verbatim: value)
                        .font(.akorio(14, .semibold))
                        .foregroundColor(AppColor.accentText)
                }

                Image(systemName: "chevron.right")
                    .font(.akorio(14, .semibold))
                    .foregroundColor(AppColor.textTertiary)
                    .accessibilityHidden(true)
            }
            .appCard(padding: AppSpacing.sm)
        }
        .buttonStyle(AppPressableCardStyle())
    }

    @ViewBuilder
    private var avatarImage: some View {
        if let photo {
            Image(uiImage: photo)
                .resizable()
                .scaledToFill()
        } else {
            ZStack {
                AppColor.accentSoft
                if let initial = settings.profileName.first {
                    Text(verbatim: String(initial).uppercased())
                        .font(.akorioFixed(44, .bold))
                } else {
                    Image(systemName: "person.fill")
                        .font(.akorio(40))
                }
            }
            .foregroundColor(AppColor.accent)
        }
    }

    private var nameButton: some View {
        Button(action: editName) {
            Text(verbatim: settings.profileName.isEmpty ? String(localized: "Adını ekle") : settings.profileName)
                .font(.akorio(24, .bold))
                .foregroundColor(AppColor.textPrimary)
                .multilineTextAlignment(.leading)
                .frame(minHeight: 44)
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text("Adını değiştir"))
    }

    private var journey: String {
        guard let day = PracticeJourney.dayNumber(of: sessions) else {
            return String(localized: "Gitar yolculuğun ilk pratikle başlıyor")
        }
        return String(localized: "Gitar yolculuğu · \(day). gün")
    }

    private func editName() {
        dialogs.present(AppDialog(
            icon: "person.fill",
            title: String(localized: "Adın"),
            textField: AppDialogTextField(placeholder: String(localized: "Adın"), initialText: settings.profileName),
            actions: [
                AppDialogAction(title: String(localized: "Kaydet")) { settings.selectProfileName($0) },
                AppDialogAction(title: String(localized: "Vazgeç"), role: .cancel),
            ]
        ))
    }

    /// Stored small: it is only ever shown as an avatar.
    private func store(_ item: PhotosPickerItem) async {
        defer { pickedPhoto = nil }
        guard let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data) else { return }

        let scale = min(1, Self.storedPhotoSide / min(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        settings.selectProfilePhoto(image.preparingThumbnail(of: size)?.jpegData(compressionQuality: 0.85))
    }
}
