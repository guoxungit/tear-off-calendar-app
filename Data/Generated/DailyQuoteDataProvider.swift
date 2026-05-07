import Foundation

struct DailyQuoteDataProvider {
    private static let resourceName = "daily-quotes-public-domain"

    var quoteCount: Int {
        Self.quotes.count
    }

    func quote(forDayKey dayKey: String) -> DailyQuote? {
        guard Self.quotes.isEmpty == false else {
            return nil
        }

        let quote = Self.quotes[stableIndex(for: dayKey, count: Self.quotes.count)]
        return DailyQuote(text: quote, author: nil)
    }

    // Source: user-provided public-domain/original sentence library.
    private static let quotes: [String] = loadQuotes()

    private func stableIndex(for dayKey: String, count: Int) -> Int {
        var value: UInt64 = 0
        for scalar in dayKey.unicodeScalars {
            value = value &* 31 &+ UInt64(scalar.value)
        }
        return Int(value % UInt64(count))
    }

    private static func loadQuotes() -> [String] {
        let bundles = [Bundle.main] + Bundle.allBundles + Bundle.allFrameworks
        guard let url = bundles.lazy.compactMap({ bundle in
            bundle.url(forResource: resourceName, withExtension: "json")
        }).first else {
            return []
        }

        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode([String].self, from: data)
        } catch {
            assertionFailure("Failed to load daily quote data: \(error.localizedDescription)")
            return []
        }
    }
}
