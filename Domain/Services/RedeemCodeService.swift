import Foundation

enum RedeemCodeError: LocalizedError, Equatable {
    case empty
    case invalid
    case alreadyUsed
    case expired
    case network
    case unknown

    var errorDescription: String? {
        switch self {
        case .empty:
            return "请输入兑换码。"
        case .invalid:
            return "兑换码无效，请检查后重新输入。"
        case .alreadyUsed:
            return "这个兑换码已经使用过了。"
        case .expired:
            return "这个兑换码已过期。"
        case .network:
            return "网络异常，请稍后重试。"
        case .unknown:
            return "兑换失败，请稍后再试。"
        }
    }
}

struct RedeemCodeRedemption: Equatable {
    let normalizedCode: String
    let entitlement: MembershipEntitlement
}

@MainActor
final class RedeemCodeService {
    private struct MockCode {
        let durationDays: Int
    }

    private enum Keys {
        static let redeemedCodes = "redeem_code_service.redeemed_codes"
    }

    private let defaults: UserDefaults
    private let calendar: Calendar
    private let validCodes: [String: MockCode]

    init(
        defaults: UserDefaults = .standard,
        calendar: Calendar = .appGregorian,
        validCodes: [String: Int] = RedeemCodeService.defaultValidCodes
    ) {
        self.defaults = defaults
        self.calendar = calendar
        self.validCodes = validCodes.mapValues { MockCode(durationDays: $0) }
    }

    private static var defaultValidCodes: [String: Int] {
        #if DEBUG
        [
            "WELCOME-365": 365,
            "SPRING-GIFT": 180,
            "MONTH-30": 30,
        ]
        #else
        [:]
        #endif
    }

    func redeem(code: String, now: Date) async throws -> RedeemCodeRedemption {
        let normalizedCode = normalize(code)
        guard normalizedCode.isEmpty == false else {
            throw RedeemCodeError.empty
        }

        switch normalizedCode {
        case "USED-CODE":
            throw RedeemCodeError.alreadyUsed
        case "EXPIRED-CODE":
            throw RedeemCodeError.expired
        case "NETWORK-ERROR":
            throw RedeemCodeError.network
        default:
            break
        }

        guard let mockCode = validCodes[normalizedCode] else {
            throw RedeemCodeError.invalid
        }

        var redeemedCodes = loadRedeemedCodes()
        guard redeemedCodes.contains(normalizedCode) == false else {
            throw RedeemCodeError.alreadyUsed
        }

        let startAt = calendar.startOfDay(for: now)
        let expireAt = calendar.date(byAdding: .day, value: mockCode.durationDays - 1, to: startAt) ?? startAt
        let entitlement = MembershipEntitlement(
            hasAccess: true,
            source: .redeemCode,
            startAt: startAt,
            expireAt: expireAt,
            lastVerifiedAt: now
        )

        redeemedCodes.insert(normalizedCode)
        saveRedeemedCodes(redeemedCodes)

        return RedeemCodeRedemption(normalizedCode: normalizedCode, entitlement: entitlement)
    }

    private func normalize(_ code: String) -> String {
        code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    }

    private func loadRedeemedCodes() -> Set<String> {
        Set(defaults.stringArray(forKey: Keys.redeemedCodes) ?? [])
    }

    private func saveRedeemedCodes(_ codes: Set<String>) {
        defaults.set(Array(codes).sorted(), forKey: Keys.redeemedCodes)
    }
}
