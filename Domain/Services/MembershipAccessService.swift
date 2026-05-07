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
    let trialState: TrialState?
    let currentDate: Date
    let isTrialActive: Bool
    let remainingTrialDays: Int
}

struct MembershipAccessService {
    private let calendar: Calendar

    init(calendar: Calendar = .appGregorian) {
        self.calendar = calendar
    }

    func makeSnapshot(
        entitlement: MembershipEntitlement,
        trialState: TrialState?,
        currentDate: Date
    ) -> MembershipAccessSnapshot {
        let normalizedDate = calendar.startOfDay(for: currentDate)
        let isTrialActive = trialState?.isActive(on: normalizedDate, calendar: calendar) ?? false
        let remainingDays = trialState?.remainingDays(on: normalizedDate, calendar: calendar) ?? 0

        return MembershipAccessSnapshot(
            entitlement: entitlement,
            trialState: trialState,
            currentDate: normalizedDate,
            isTrialActive: isTrialActive,
            remainingTrialDays: remainingDays
        )
    }

    func hasFullAccess(snapshot: MembershipAccessSnapshot) -> Bool {
        snapshot.entitlement.isActive
    }

    func isTrialActive(snapshot: MembershipAccessSnapshot) -> Bool {
        snapshot.isTrialActive
    }

    func canUseTodayTear(snapshot: MembershipAccessSnapshot) -> Bool {
        hasFullAccess(snapshot: snapshot) || isTrialActive(snapshot: snapshot)
    }

    func canUseCalendarView(snapshot: MembershipAccessSnapshot) -> Bool {
        hasFullAccess(snapshot: snapshot) || isTrialActive(snapshot: snapshot)
    }

    func canUseAnniversary(snapshot: MembershipAccessSnapshot) -> Bool {
        hasFullAccess(snapshot: snapshot)
    }

    func canUseReminder(snapshot: MembershipAccessSnapshot) -> Bool {
        hasFullAccess(snapshot: snapshot)
    }

    func canUseTextAssistant(snapshot: MembershipAccessSnapshot) -> Bool {
        hasFullAccess(snapshot: snapshot)
    }

    func canUseEnhancedDateContent(snapshot: MembershipAccessSnapshot) -> Bool {
        hasFullAccess(snapshot: snapshot) || isTrialActive(snapshot: snapshot)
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
