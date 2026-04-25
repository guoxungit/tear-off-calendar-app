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

    func showReminderCenter() {
        presentedSheet = .reminderCenter
    }

    func showSettingsCenter() {
        presentedSheet = .settingsCenter
    }

    func showMembershipPaywall(source: String) {
        presentedSheet = .membershipPaywall(source)
    }
}

enum AppTab: Hashable {
    case today
    case calendar
    case profile
}

enum AppSheetDestination: Identifiable, Equatable {
    case anniversaryCenter
    case progressCenter
    case reminderCenter
    case settingsCenter
    case membershipPaywall(String)

    var id: String {
        switch self {
        case .anniversaryCenter:
            return "anniversary-center"
        case .progressCenter:
            return "progress-center"
        case .reminderCenter:
            return "reminder-center"
        case .settingsCenter:
            return "settings-center"
        case let .membershipPaywall(source):
            return "membership-paywall-\(source)"
        }
    }
}
