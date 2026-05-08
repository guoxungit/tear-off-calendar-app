import SwiftUI

struct AppSheetContainer: View {
    let destination: AppSheetDestination

    var body: some View {
        switch destination {
        case .anniversaryCenter:
            AnniversaryCenterView()
        case .progressCenter:
            ProgressCenterView()
        case .reminderCenter:
            ReminderSettingsView()
        case .settingsCenter:
            SettingsRootView()
        case let .membershipPaywall(source):
            MembershipPaywallView(source: source)
        case let .redeemCode(source):
            RedeemCodeView(source: source)
        case .themeCenter:
            ThemeCenterView()
        case .appIconCenter:
            AppIconCenterView()
        case .textAssistant:
            TextAssistantSheet()
        }
    }
}
