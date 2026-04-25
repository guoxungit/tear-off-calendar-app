import Foundation

enum MembershipSource: String, Codable, Equatable {
    case subscriptionMonthly
    case subscriptionYearly
    case redeemCode
    case manualGrant
    case legacyCompensation
}

enum MembershipPlan: String, Codable, Equatable {
    case monthly
    case yearly
}
