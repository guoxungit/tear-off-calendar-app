import Foundation
import UserNotifications

enum OnboardingStage: String, Codable {
    case welcome
    case tearGuide
    case anniversaryPrompt
    case reminderPrompt
    case done
}

enum ReminderAuthorizationState: String, Codable {
    case unknown
    case notDetermined
    case denied
    case authorized

    init(status: UNAuthorizationStatus) {
        switch status {
        case .notDetermined:
            self = .notDetermined
        case .denied:
            self = .denied
        case .authorized, .ephemeral, .provisional:
            self = .authorized
        @unknown default:
            self = .unknown
        }
    }
}

struct AnalyticsEvent: Codable, Identifiable, Equatable {
    let id: UUID
    let name: String
    let detail: String?
    let timestamp: Date

    init(id: UUID = UUID(), name: String, detail: String?, timestamp: Date) {
        self.id = id
        self.name = name
        self.detail = detail
        self.timestamp = timestamp
    }
}

@MainActor
final class AppPreferencesStore: ObservableObject {
    @Published private(set) var onboardingStage: OnboardingStage
    @Published private(set) var membershipEntitlement: MembershipEntitlement
    @Published private(set) var trialState: TrialState?
    @Published private(set) var reminderAuthorizationState: ReminderAuthorizationState = .unknown
    @Published var reminderEnabled: Bool
    @Published var reminderHour: Int
    @Published var reminderMinute: Int
    @Published private(set) var soundAndHapticsEnabled: Bool
    @Published private(set) var acceptedHolidaySuggestionDayKey: String?
    @Published private(set) var dismissedHolidaySuggestionDayKey: String?
    @Published private(set) var eventLog: [AnalyticsEvent]

    private let defaults: UserDefaults
    private let notificationCenter: UNUserNotificationCenter

    private enum Keys {
        static let onboardingStage = "app_preferences.onboarding_stage"
        static let reminderEnabled = "app_preferences.reminder_enabled"
        static let reminderHour = "app_preferences.reminder_hour"
        static let reminderMinute = "app_preferences.reminder_minute"
        static let soundAndHapticsEnabled = "app_preferences.sound_and_haptics_enabled"
        static let eventLog = "app_preferences.event_log"
        static let membershipEntitlement = "app_preferences.membership_entitlement"
        static let trialState = "app_preferences.trial_state"
        static let trialExpiredEventLogged = "app_preferences.trial_expired_event_logged"
        static let acceptedHolidaySuggestionDayKey = "app_preferences.accepted_holiday_suggestion_day_key"
        static let dismissedHolidaySuggestionDayKey = "app_preferences.dismissed_holiday_suggestion_day_key"
    }

    init(
        defaults: UserDefaults = .standard,
        notificationCenter: UNUserNotificationCenter = .current()
    ) {
        self.defaults = defaults
        self.notificationCenter = notificationCenter
        self.onboardingStage = OnboardingStage(
            rawValue: defaults.string(forKey: Keys.onboardingStage) ?? OnboardingStage.welcome.rawValue
        ) ?? .welcome
        self.membershipEntitlement = Self.loadMembershipEntitlement(from: defaults)
        self.trialState = Self.loadTrialState(from: defaults)
        self.reminderEnabled = defaults.bool(forKey: Keys.reminderEnabled)
        self.reminderHour = defaults.object(forKey: Keys.reminderHour) as? Int ?? 21
        self.reminderMinute = defaults.object(forKey: Keys.reminderMinute) as? Int ?? 0
        self.soundAndHapticsEnabled = defaults.object(forKey: Keys.soundAndHapticsEnabled) as? Bool ?? true
        self.acceptedHolidaySuggestionDayKey = defaults.string(forKey: Keys.acceptedHolidaySuggestionDayKey)
        self.dismissedHolidaySuggestionDayKey = defaults.string(forKey: Keys.dismissedHolidaySuggestionDayKey)
        self.eventLog = Self.loadEvents(from: defaults)
    }

    func ensureTrialInitialized(now: Date, calendar: Calendar = .appGregorian) -> Bool {
        guard trialState == nil else {
            return false
        }

        let normalizedNow = calendar.startOfDay(for: now)
        let expireAt = calendar.date(byAdding: .day, value: 14, to: normalizedNow) ?? normalizedNow
        let state = TrialState(
            firstLaunchAt: normalizedNow,
            trialDays: 15,
            trialExpireAt: expireAt
        )

        trialState = state
        persistTrialState(state)
        recordEvent(name: "trial_start", detail: "15_days", timestamp: normalizedNow)
        return true
    }

    func updateMembershipEntitlement(_ entitlement: MembershipEntitlement) {
        membershipEntitlement = entitlement

        if let data = try? JSONEncoder().encode(entitlement) {
            defaults.set(data, forKey: Keys.membershipEntitlement)
        }
    }

    func currentMembershipSnapshot(
        now: Date,
        accessService: MembershipAccessService,
        calendar: Calendar = .appGregorian
    ) -> MembershipAccessSnapshot {
        let snapshot = accessService.makeSnapshot(
            entitlement: membershipEntitlement,
            trialState: trialState,
            currentDate: now
        )

        if snapshot.isTrialActive == false,
           membershipEntitlement.isActive == false,
           defaults.bool(forKey: Keys.trialExpiredEventLogged) == false,
           trialState != nil {
            recordEvent(name: "trial_expired", detail: "15_days", timestamp: calendar.startOfDay(for: now))
            defaults.set(true, forKey: Keys.trialExpiredEventLogged)
        }

        return snapshot
    }

    func completeWelcome() {
        setOnboardingStage(.tearGuide)
    }

    func advanceAfterFirstTear() {
        guard onboardingStage == .tearGuide else {
            return
        }

        setOnboardingStage(.anniversaryPrompt)
    }

    func completeAnniversaryPrompt() {
        guard onboardingStage == .anniversaryPrompt else {
            return
        }

        setOnboardingStage(.reminderPrompt)
    }

    func completeReminderPrompt() {
        guard onboardingStage == .reminderPrompt else {
            return
        }

        setOnboardingStage(.done)
    }

    func setOnboardingStage(_ stage: OnboardingStage) {
        onboardingStage = stage
        defaults.set(stage.rawValue, forKey: Keys.onboardingStage)
    }

    func refreshReminderAuthorizationStatus() async {
        let settings = await notificationCenter.notificationSettings()
        reminderAuthorizationState = ReminderAuthorizationState(status: settings.authorizationStatus)
    }

    func requestReminderAuthorization() async -> ReminderAuthorizationState {
        do {
            _ = try await notificationCenter.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            reminderAuthorizationState = .denied
            return reminderAuthorizationState
        }

        await refreshReminderAuthorizationStatus()
        return reminderAuthorizationState
    }

    func updateReminder(enabled: Bool, hour: Int? = nil, minute: Int? = nil) async {
        if let hour {
            reminderHour = hour
            defaults.set(hour, forKey: Keys.reminderHour)
        }

        if let minute {
            reminderMinute = minute
            defaults.set(minute, forKey: Keys.reminderMinute)
        }

        reminderEnabled = enabled
        defaults.set(enabled, forKey: Keys.reminderEnabled)

        if enabled {
            if reminderAuthorizationState != .authorized {
                let status = await requestReminderAuthorization()
                if status != .authorized {
                    reminderEnabled = false
                    defaults.set(false, forKey: Keys.reminderEnabled)
                    return
                }
            }

            await scheduleDailyReminder()
        } else {
            notificationCenter.removePendingNotificationRequests(withIdentifiers: [Self.dailyReminderIdentifier])
        }
    }

    func updateSoundAndHaptics(enabled: Bool) async {
        soundAndHapticsEnabled = enabled
        defaults.set(enabled, forKey: Keys.soundAndHapticsEnabled)
        recordEvent(name: "sound_haptics_toggle", detail: enabled ? "on" : "off")

        if reminderEnabled {
            await scheduleDailyReminder()
        }
    }

    func acceptHolidaySuggestion(dayKey: String) {
        acceptedHolidaySuggestionDayKey = dayKey
        defaults.set(dayKey, forKey: Keys.acceptedHolidaySuggestionDayKey)

        if dismissedHolidaySuggestionDayKey == dayKey {
            dismissedHolidaySuggestionDayKey = nil
            defaults.removeObject(forKey: Keys.dismissedHolidaySuggestionDayKey)
        }
    }

    func dismissHolidaySuggestion(dayKey: String) {
        dismissedHolidaySuggestionDayKey = dayKey
        defaults.set(dayKey, forKey: Keys.dismissedHolidaySuggestionDayKey)
    }

    func recordEvent(name: String, detail: String? = nil, timestamp: Date = .now) {
        eventLog.insert(AnalyticsEvent(name: name, detail: detail, timestamp: timestamp), at: 0)
        eventLog = Array(eventLog.prefix(40))

        if let data = try? JSONEncoder().encode(eventLog) {
            defaults.set(data, forKey: Keys.eventLog)
        }
    }

    private func scheduleDailyReminder() async {
        notificationCenter.removePendingNotificationRequests(withIdentifiers: [Self.dailyReminderIdentifier])

        let content = UNMutableNotificationContent()
        content.title = "可撕日历"
        content.body = "今天这一页还没有翻开，留一点时间给自己。"
        content.sound = soundAndHapticsEnabled ? .default : nil

        var dateComponents = DateComponents()
        dateComponents.hour = reminderHour
        dateComponents.minute = reminderMinute

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(
            identifier: Self.dailyReminderIdentifier,
            content: content,
            trigger: trigger
        )

        try? await notificationCenter.add(request)
    }

    private static let dailyReminderIdentifier = "tear-off-calendar.daily-reminder"

    private func persistTrialState(_ state: TrialState) {
        if let data = try? JSONEncoder().encode(state) {
            defaults.set(data, forKey: Keys.trialState)
        }
    }

    private static func loadEvents(from defaults: UserDefaults) -> [AnalyticsEvent] {
        guard let data = defaults.data(forKey: Keys.eventLog),
              let events = try? JSONDecoder().decode([AnalyticsEvent].self, from: data) else {
            return []
        }

        return events.sorted(by: { $0.timestamp > $1.timestamp })
    }

    private static func loadMembershipEntitlement(from defaults: UserDefaults) -> MembershipEntitlement {
        guard let data = defaults.data(forKey: Keys.membershipEntitlement),
              let entitlement = try? JSONDecoder().decode(MembershipEntitlement.self, from: data) else {
            return .empty
        }

        return entitlement
    }

    private static func loadTrialState(from defaults: UserDefaults) -> TrialState? {
        guard let data = defaults.data(forKey: Keys.trialState),
              let state = try? JSONDecoder().decode(TrialState.self, from: data) else {
            return nil
        }

        return state
    }
}
