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
        hasAccess
    }
}
