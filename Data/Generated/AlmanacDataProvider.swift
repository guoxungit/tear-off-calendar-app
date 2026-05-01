import Foundation

struct AlmanacDataProvider {
    static let coveredYears: ClosedRange<Int> = 2024...2026
    private static let resourceName = "almanac-2024-2026"

    func hasStaticData(forYear year: Int) -> Bool {
        Self.coveredYears.contains(year)
    }

    func almanac(forDayKey dayKey: String) -> DayAlmanac? {
        Self.entries[dayKey]
    }

    // Source: 6tail/lunar-python (https://github.com/6tail/lunar-python), MIT License.
    private static let entries: [String: DayAlmanac] = loadEntries()

    private static func loadEntries() -> [String: DayAlmanac] {
        let bundles = [Bundle.main] + Bundle.allBundles + Bundle.allFrameworks
        guard let url = bundles.lazy.compactMap({ bundle in
            bundle.url(forResource: resourceName, withExtension: "json")
        }).first else {
            return [:]
        }

        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode([String: DayAlmanac].self, from: data)
        } catch {
            assertionFailure("Failed to load almanac data: \(error.localizedDescription)")
            return [:]
        }
    }
}
