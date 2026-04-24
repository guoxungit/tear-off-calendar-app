import SwiftUI

struct AppSheetContainer: View {
    let destination: AppSheetDestination

    var body: some View {
        switch destination {
        case let .archiveCenter(date):
            ArchiveCenterView(initialFocusDate: date)
        case let .archiveDetail(date):
            NavigationStack {
                ArchiveDetailView(date: date)
            }
        case .anniversaryCenter:
            AnniversaryCenterView()
        case .progressCenter:
            ProgressCenterView()
        }
    }
}
