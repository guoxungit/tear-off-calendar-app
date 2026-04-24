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
    @Published private(set) var reminderAuthorizationState: ReminderAuthorizationState = .unknown
    @Published var reminderEnabled: Bool
    @Published var reminderHour: Int
    @Published var reminderMinute: Int
    @Published private(set) var eventLog: [AnalyticsEvent]

    private let defaults: UserDefaults
    private let notificationCenter: UNUserNotificationCenter

    private enum Keys {
        static let onboardingStage = "app_preferences.onboarding_stage"
        static let reminderEnabled = "app_preferences.reminder_enabled"
        static let reminderHour = "app_preferences.reminder_hour"
        static let reminderMinute = "app_preferences.reminder_minute"
        static let eventLog = "app_preferences.event_log"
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
        self.reminderEnabled = defaults.bool(forKey: Keys.reminderEnabled)
        self.reminderHour = defaults.object(forKey: Keys.reminderHour) as? Int ?? 21
        self.reminderMinute = defaults.object(forKey: Keys.reminderMinute) as? Int ?? 0
        self.eventLog = Self.loadEvents(from: defaults)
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
        content.sound = .default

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

    private static func loadEvents(from defaults: UserDefaults) -> [AnalyticsEvent] {
        guard let data = defaults.data(forKey: Keys.eventLog),
              let events = try? JSONDecoder().decode([AnalyticsEvent].self, from: data) else {
            return []
        }

        return events.sorted(by: { $0.timestamp > $1.timestamp })
    }
}
