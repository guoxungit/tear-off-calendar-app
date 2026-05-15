import SwiftData
import SwiftUI

@main
struct TearOffCalendarApp: App {
    @StateObject private var dependencies = AppDependencies()
    @StateObject private var router = AppRouter()

    private let modelContainerResult = AppModelContainerFactory.make()

    var body: some Scene {
        WindowGroup {
            AppRootView(
                persistenceWarning: modelContainerResult.warningMessage,
                allowsPersistentWrites: modelContainerResult.allowsUserWrites
            )
                .environmentObject(dependencies)
                .environmentObject(router)
                .environmentObject(dependencies.membershipStore)
                .environmentObject(dependencies.preferencesStore)
        }
        .modelContainer(modelContainerResult.container)
    }
}
