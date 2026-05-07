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

    func showRedeemCode(source: String) {
        presentedSheet = .redeemCode(source)
    }

    func showThemeCenter() {
        presentedSheet = .themeCenter
    }

    func showAppIconCenter() {
        presentedSheet = .appIconCenter
    }

    func showTextAssistant() {
        presentedSheet = .textAssistant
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
    case redeemCode(String)
    case themeCenter
    case appIconCenter
    case textAssistant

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
        case let .redeemCode(source):
            return "redeem-code-\(source)"
        case .themeCenter:
            return "theme-center"
        case .appIconCenter:
            return "app-icon-center"
        case .textAssistant:
            return "text-assistant"
        }
    }
}
