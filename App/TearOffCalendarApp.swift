import SwiftData
import SwiftUI

@main
struct TearOffCalendarApp: App {
    @StateObject private var dependencies = AppDependencies()
    @StateObject private var router = AppRouter()

    private let sharedModelContainer: ModelContainer = {
        let schema = Schema([
            CalendarBook.self,
            UserCalendarState.self,
            TearPageRecord.self,
            Anniversary.self
        ])

        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Failed to create model container: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            AppRootView()
                .environmentObject(dependencies)
                .environmentObject(router)
                .environmentObject(dependencies.membershipStore)
                .environmentObject(dependencies.preferencesStore)
        }
        .modelContainer(sharedModelContainer)
    }
}
