import Foundation

struct TrialState: Codable, Equatable {
    let firstLaunchAt: Date
    let trialDays: Int
    let trialExpireAt: Date

    func isActive(on currentDate: Date, calendar: Calendar = .appGregorian) -> Bool {
        calendar.startOfDay(for: currentDate) <= calendar.startOfDay(for: trialExpireAt)
    }

    func remainingDays(on currentDate: Date, calendar: Calendar = .appGregorian) -> Int {
        let now = calendar.startOfDay(for: currentDate)
        let expireAt = calendar.startOfDay(for: trialExpireAt)
        let delta = calendar.dateComponents([.day], from: now, to: expireAt).day ?? -1
        return max(0, delta + 1)
    }
}
