import Foundation

enum FeatureGate: Equatable {
    case basicTodayTear
    case catchUpTear
    case calendarView
    case anniversary
    case reminder
    case enhancedDateContent
    case historyBrowse
    case appearanceTheme
    case appIcon
    case textAssistant
}

struct MembershipAccessSnapshot: Equatable {
    let entitlement: MembershipEntitlement
    let currentDate: Date
}

struct MembershipAccessService {
    private let calendar: Calendar

    init(calendar: Calendar = .appGregorian) {
        self.calendar = calendar
    }

    func makeSnapshot(
        entitlement: MembershipEntitlement,
        currentDate: Date
    ) -> MembershipAccessSnapshot {
        let normalizedDate = calendar.startOfDay(for: currentDate)

        return MembershipAccessSnapshot(
            entitlement: entitlement,
            currentDate: normalizedDate
        )
    }

    func hasFullAccess(snapshot: MembershipAccessSnapshot) -> Bool {
        snapshot.entitlement.isActive(on: snapshot.currentDate, calendar: calendar)
    }

    func canUseTodayTear(snapshot: MembershipAccessSnapshot) -> Bool {
        true
    }

    func canUseCalendarView(snapshot: MembershipAccessSnapshot) -> Bool {
        true
    }

    func canUseAnniversary(snapshot: MembershipAccessSnapshot) -> Bool {
        hasFullAccess(snapshot: snapshot)
    }

    func canUseReminder(snapshot: MembershipAccessSnapshot) -> Bool {
        true
    }

    func canUseTextAssistant(snapshot: MembershipAccessSnapshot) -> Bool {
        hasFullAccess(snapshot: snapshot)
    }

    func canUseEnhancedDateContent(snapshot: MembershipAccessSnapshot) -> Bool {
        true
    }

    func canUseCatchUpTear(snapshot: MembershipAccessSnapshot) -> Bool {
        hasFullAccess(snapshot: snapshot)
    }

    func shouldShowPaywall(for feature: FeatureGate, snapshot: MembershipAccessSnapshot) -> Bool {
        switch feature {
        case .basicTodayTear:
            return canUseTodayTear(snapshot: snapshot) == false
        case .catchUpTear:
            return canUseCatchUpTear(snapshot: snapshot) == false
        case .calendarView:
            return canUseCalendarView(snapshot: snapshot) == false
        case .anniversary:
            return canUseAnniversary(snapshot: snapshot) == false
        case .reminder:
            return canUseReminder(snapshot: snapshot) == false
        case .textAssistant:
            return canUseTextAssistant(snapshot: snapshot) == false
        case .enhancedDateContent, .historyBrowse, .appearanceTheme, .appIcon:
            return hasFullAccess(snapshot: snapshot) == false
        }
    }
}
