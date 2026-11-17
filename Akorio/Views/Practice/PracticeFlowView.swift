//
//  PracticeFlowView.swift
//  Akorio
//
//  Created by Begüm Arıcı on 29.09.2026.
//

import SwiftUI

struct PracticeFlowView: View {
    @Bindable var viewModel: AppViewModel

    var body: some View {
        NavigationStack {
            practiceScreen
                .toolbar(.hidden, for: .navigationBar)
                // The summary page exists exactly while there is a summary:
                // it is pushed when the session finishes and popped as soon as
                // the summary is cleared. Tracking a separate path could fall
                // out of step with the session and leave a blank page behind.
                .navigationDestination(item: Bindable(viewModel.session).currentSummary) { summary in
                    ZStack {
                        AkorioBackground()

                        PracticeSummaryView(
                            summary: summary,
                            onRepeat: viewModel.session.repeatSession,
                            onReturnHome: viewModel.returnHomeFromPracticeSummary
                        )
                    }
                    .toolbar(.hidden, for: .navigationBar)
                }
        }
        .interactiveDismissDisabled()
    }

    private var practiceScreen: some View {
        ZStack {
            AppBackground()
            PracticeView(viewModel: viewModel)
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}
