import Foundation

struct MembershipEntitlement: Codable, Equatable {
    let hasAccess: Bool
    let source: MembershipSource?
    let startAt: Date?
    let expireAt: Date?
    let lastVerifiedAt: Date?

    static let empty = MembershipEntitlement(
        hasAccess: false,
        source: nil,
        startAt: nil,
        expireAt: nil,
        lastVerifiedAt: nil
    )

    var isActive: Bool {
        isActive(on: Date(), calendar: .appGregorian)
    }

    func isActive(on date: Date, calendar: Calendar = .appGregorian) -> Bool {
        guard hasAccess else {
            return false
        }

        guard let expireAt else {
            return true
        }

        let currentDay = calendar.startOfDay(for: date)
        let expiryDay = calendar.startOfDay(for: expireAt)
        return expiryDay >= currentDay
    }
}
