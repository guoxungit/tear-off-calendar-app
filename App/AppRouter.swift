import Foundation

final class AppRouter: ObservableObject {
    @Published var selectedTab: AppTab = .today
    @Published var presentedSheet: AppSheetDestination?

    func showArchiveCenter(focusingOn date: Date? = nil) {
        presentedSheet = .archiveCenter(date)
    }

    func showArchiveDetail(for date: Date) {
        presentedSheet = .archiveDetail(date)
    }

    func showAnniversaryCenter() {
        presentedSheet = .anniversaryCenter
    }

    func showProgressCenter() {
        presentedSheet = .progressCenter
    }
}

enum AppTab: Hashable {
    case today
    case calendar
    case books
    case profile
}

enum AppSheetDestination: Identifiable, Equatable {
    case archiveCenter(Date?)
    case archiveDetail(Date)
    case anniversaryCenter
    case progressCenter

    var id: String {
        switch self {
        case let .archiveCenter(date):
            if let date {
                return "archive-center-\(date.timeIntervalSince1970)"
            }
            return "archive-center"
        case let .archiveDetail(date):
            return "archive-detail-\(date.timeIntervalSince1970)"
        case .anniversaryCenter:
            return "anniversary-center"
        case .progressCenter:
            return "progress-center"
        }
    }
}
