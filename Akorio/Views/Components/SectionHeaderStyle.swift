//
//  SectionHeaderStyle.swift
//  Akorio
//

import SwiftUI

extension Text {
    /// Small tracked caps label above a group of controls.
    func sectionHeaderStyle() -> some View {
        self
            .font(.akorio(11, .semibold))
            .tracking(0.6)
            .foregroundColor(AppColor.textSecondary)
    }
}
