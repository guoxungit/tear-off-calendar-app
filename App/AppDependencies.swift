import Foundation

@MainActor
final class AppDependencies: ObservableObject {
    let dateProvider: DateProviding
    let bootstrapper: CalendarBootstrapper
    let stateQueryService: CalendarStateQueryService
    let dayContentService: DayContentService
    let featuredAnniversaryService: FeaturedAnniversaryService
    let tearFlowService: TearFlowService
    let membershipAccessService: MembershipAccessService
    let bookLibraryService: BookLibraryService
    let preferencesStore: AppPreferencesStore
    let purchaseStore: PurchaseStore

    init(
        dateProvider: DateProviding = SystemDateProvider(),
        bootstrapper: CalendarBootstrapper? = nil,
        stateQueryService: CalendarStateQueryService = CalendarStateQueryService(),
        dayContentService: DayContentService = DayContentService(),
        featuredAnniversaryService: FeaturedAnniversaryService = FeaturedAnniversaryService(),
        tearFlowService: TearFlowService = TearFlowService(),
        membershipAccessService: MembershipAccessService = MembershipAccessService(),
        bookLibraryService: BookLibraryService = BookLibraryService(),
        preferencesStore: AppPreferencesStore = AppPreferencesStore(),
        purchaseStore: PurchaseStore = PurchaseStore()
    ) {
        self.dateProvider = dateProvider
        self.bootstrapper = bootstrapper ?? CalendarBootstrapper()
        self.stateQueryService = stateQueryService
        self.dayContentService = dayContentService
        self.featuredAnniversaryService = featuredAnniversaryService
        self.tearFlowService = tearFlowService
        self.membershipAccessService = membershipAccessService
        self.bookLibraryService = bookLibraryService
        self.preferencesStore = preferencesStore
        self.purchaseStore = purchaseStore
    }
}
