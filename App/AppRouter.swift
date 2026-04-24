import Foundation

final class AppRouter: ObservableObject {
    @Published var selectedTab: AppTab = .today
    @Published var presentedSheet: AppSheetDestination?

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
    case anniversaryCenter
    case progressCenter

    var id: String {
        switch self {
        case .anniversaryCenter:
            return "anniversary-center"
        case .progressCenter:
            return "progress-center"
        }
    }
}
