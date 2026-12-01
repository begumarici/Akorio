//
//  AppWheelPicker.swift
//  Akorio
//

import SwiftUI

/// A horizontal number wheel, like the Clock app's picker laid on its side.
///
/// The selected number is bold and orange, sits in a soft highlight at the
/// centre, and the wheel opens already centred on `value`. Scrolling reports
/// each new number through `onChange`, with a haptic tick per number when enabled,
/// and changing `value` from outside moves the wheel.
struct AppWheelPicker: View {
    let value: Int
    let range: ClosedRange<Int>
    let title: String
    let hapticEnabled: Bool
    /// Width of one item: wider for text labels like "Maj7".
    var itemWidth: CGFloat = 44
    /// Row height and text sizes (selected, others); larger for hero pickers.
    var itemHeight: CGFloat = 44
    var selectedFontSize: CGFloat = 22
    var fontSize: CGFloat = 16
    /// The text shown for an item; numbers by default.
    var label: (Int) -> String = { "\($0)" }
    let onChange: (Int) -> Void

    @State private var position: Int?
    /// True while a finger is dragging or the wheel is coasting; programmatic
    /// scrolls (opening centred, ±1 from VoiceOver) stay silent.
    @State private var isUserScrolling = false

    var body: some View {
        GeometryReader { proxy in
            ScrollViewReader { reader in
                ScrollView(.horizontal) {
                    // Not lazy: there are at most ~200 short labels, and the
                    // value to centre must exist when the wheel first lays out.
                    HStack(spacing: 0) {
                        ForEach(Array(range), id: \.self) { number in
                            // Bold + accent follows the stored value, which
                            // tracks the wheel live while scrolling.
                            let isCurrent = number == value
                            Text(label(number))
                                .font(.akorio(isCurrent ? selectedFontSize : fontSize, isCurrent ? .bold : .medium))
                                .foregroundColor(isCurrent ? AppColor.accentText : AppColor.textTertiary)
                                .monospacedDigit()
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                                .frame(width: itemWidth, height: itemHeight)
                                .id(number)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollIndicators(.hidden)
                .contentMargins(.horizontal, max(0, (proxy.size.width - itemWidth) / 2), for: .scrollContent)
                .scrollTargetBehavior(.viewAligned)
                .scrollPosition(id: $position, anchor: .center)
                .onScrollPhaseChange { _, newPhase in
                    isUserScrolling = newPhase == .tracking
                        || newPhase == .interacting
                        || newPhase == .decelerating
                }
                // A tick every time a new number passes the centre, like
                // Apple's pickers. (The position binding only reports once the
                // wheel settles, so it can't drive this.)
                .onScrollGeometryChange(for: Int.self) { geometry in
                    let centre = geometry.contentOffset.x + proxy.size.width / 2
                    return Int((centre / itemWidth).rounded(.down))
                } action: { oldIndex, newIndex in
                    guard isUserScrolling, oldIndex != newIndex else { return }
                    AkorioHaptics.selection(enabled: hapticEnabled)
                }
                // Open centred on the current value. Runs again once the real
                // width is known (it is 0 on the very first layout pass).
                .task(id: proxy.size.width) {
                    await Task.yield()
                    reader.scrollTo(value, anchor: .center)
                    position = value
                }
            }
        }
        .frame(height: itemHeight)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.small)
                .fill(AppColor.accentSoft)
                .frame(width: itemWidth + 8)
        )
        .mask(
            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0),
                    .init(color: .black, location: 0.25),
                    .init(color: .black, location: 0.75),
                    .init(color: .clear, location: 1),
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .onChange(of: position) { _, newPosition in
            guard let newPosition, newPosition != value else { return }
            onChange(newPosition)
        }
        .onChange(of: value) { _, newValue in
            // ± buttons (or any outside change) move the wheel too.
            if position != newValue {
                withAnimation(.easeOut(duration: 0.2)) { position = newValue }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(label(value))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: onChange((value + 1).clamped(to: range))
            case .decrement: onChange((value - 1).clamped(to: range))
            @unknown default: break
            }
        }
    }
}
