import XCTest

@testable import TearOffCalendar

@MainActor
final class RedeemCodeServiceTests: XCTestCase {
    func testRedeemValidCodeReturnsEntitlement() async throws {
        let defaults = UserDefaults(suiteName: #function)!
        defaults.removePersistentDomain(forName: #function)
        let service = RedeemCodeService(defaults: defaults, calendar: .appGregorian)

        let result = try await service.redeem(
            code: " welcome-365 ",
            now: fixedDate(year: 2026, month: 4, day: 25)
        )

        XCTAssertEqual(result.normalizedCode, "WELCOME-365")
        XCTAssertEqual(result.entitlement.source, .redeemCode)
        XCTAssertTrue(result.entitlement.hasAccess)
        XCTAssertEqual(result.entitlement.expireAt, fixedDate(year: 2027, month: 4, day: 24))
    }

    func testRedeemSameCodeTwiceReturnsAlreadyUsed() async throws {
        let defaults = UserDefaults(suiteName: #function)!
        defaults.removePersistentDomain(forName: #function)
        let service = RedeemCodeService(defaults: defaults, calendar: .appGregorian)
        _ = try await service.redeem(
            code: "MONTH-30",
            now: fixedDate(year: 2026, month: 4, day: 25)
        )

        do {
            _ = try await service.redeem(
                code: "MONTH-30",
                now: fixedDate(year: 2026, month: 4, day: 25)
            )
            XCTFail("Expected already used error")
        } catch let error as RedeemCodeError {
            XCTAssertEqual(error, .alreadyUsed)
        }
    }

    func testRedeemRejectsWhenNoCodesAreConfigured() async {
        let defaults = UserDefaults(suiteName: #function)!
        defaults.removePersistentDomain(forName: #function)
        let service = RedeemCodeService(defaults: defaults, calendar: .appGregorian, validCodes: [:])

        await assertRedeemError(service: service, code: "WELCOME-365", expected: .invalid)
    }

    func testRedeemErrorCodesMapToKnownFailures() async {
        let defaults = UserDefaults(suiteName: #function)!
        defaults.removePersistentDomain(forName: #function)
        let service = RedeemCodeService(defaults: defaults, calendar: .appGregorian)

        await assertRedeemError(service: service, code: "USED-CODE", expected: .alreadyUsed)
        await assertRedeemError(service: service, code: "EXPIRED-CODE", expected: .expired)
        await assertRedeemError(service: service, code: "NETWORK-ERROR", expected: .network)
        await assertRedeemError(service: service, code: "BAD-CODE", expected: .invalid)
    }

    private func assertRedeemError(
        service: RedeemCodeService,
        code: String,
        expected: RedeemCodeError
    ) async {
        do {
            _ = try await service.redeem(code: code, now: fixedDate(year: 2026, month: 4, day: 25))
            XCTFail("Expected \(expected)")
        } catch let error as RedeemCodeError {
            XCTAssertEqual(error, expected)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    private func fixedDate(year: Int, month: Int, day: Int) -> Date {
        var components = DateComponents()
        components.calendar = .appGregorian
        components.timeZone = Calendar.appGregorian.timeZone
        components.year = year
        components.month = month
        components.day = day
        components.hour = 12
        return components.date.map { Calendar.appGregorian.startOfDay(for: $0) } ?? .distantPast
    }
}
