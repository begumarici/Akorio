//
//  KeepScreenAwake.swift
//  Akorio
//

import SwiftUI
import UIKit

extension View {
    /// Stops the screen from locking while `isAwake` holds, and always releases it when the screen goes away.
    func keepsScreenAwake(_ isAwake: Bool) -> some View {
        onAppear { UIApplication.shared.isIdleTimerDisabled = isAwake }
            .onChange(of: isAwake) { _, awake in UIApplication.shared.isIdleTimerDisabled = awake }
            .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }
}
