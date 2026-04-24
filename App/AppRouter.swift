import Foundation

final class AppRouter: ObservableObject {
    @Published var selectedTab: AppTab = .today
}

enum AppTab: Hashable {
    case today
    case calendar
    case books
    case profile
}

