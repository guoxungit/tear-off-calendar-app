import Foundation

@MainActor
final class AppDependencies: ObservableObject {
    @Published private(set) var currentDate: Date

    let dateProvider: DateProviding
    let bootstrapper: CalendarBootstrapper
    let stateQueryService: CalendarStateQueryService
    let dayContentService: DayContentService
    let featuredAnniversaryService: FeaturedAnniversaryService
    let tearFlowService: TearFlowService
    let membershipAccessService: MembershipAccessService
    let themeAppearanceService: ThemeAppearanceService
    let redeemCodeService: RedeemCodeService
    let membershipMigrationService: MembershipMigrationService
    let preferencesStore: AppPreferencesStore
    let membershipStore: MembershipStore

    private let calendar: Calendar

    init(
        dateProvider: DateProviding = SystemDateProvider(),
        bootstrapper: CalendarBootstrapper? = nil,
        stateQueryService: CalendarStateQueryService = CalendarStateQueryService(),
        dayContentService: DayContentService = DayContentService(),
        featuredAnniversaryService: FeaturedAnniversaryService = FeaturedAnniversaryService(),
        tearFlowService: TearFlowService = TearFlowService(),
        membershipAccessService: MembershipAccessService = MembershipAccessService(),
        themeAppearanceService: ThemeAppearanceService = ThemeAppearanceService(),
        redeemCodeService: RedeemCodeService = RedeemCodeService(),
        membershipMigrationService: MembershipMigrationService = MembershipMigrationService(),
        preferencesStore: AppPreferencesStore = AppPreferencesStore(),
        membershipStore: MembershipStore = MembershipStore(),
        calendar: Calendar = .appGregorian
    ) {
        self.dateProvider = dateProvider
        self.calendar = calendar
        self.currentDate = calendar.startOfDay(for: dateProvider.now())
        self.bootstrapper = bootstrapper ?? CalendarBootstrapper()
        self.stateQueryService = stateQueryService
        self.dayContentService = dayContentService
        self.featuredAnniversaryService = featuredAnniversaryService
        self.tearFlowService = tearFlowService
        self.membershipAccessService = membershipAccessService
        self.themeAppearanceService = themeAppearanceService
        self.redeemCodeService = redeemCodeService
        self.membershipMigrationService = membershipMigrationService
        self.preferencesStore = preferencesStore
        self.membershipStore = membershipStore
    }

    @discardableResult
    func refreshCurrentDate() -> Bool {
        let refreshedDate = calendar.startOfDay(for: dateProvider.now())
        guard calendar.isDate(refreshedDate, inSameDayAs: currentDate) == false else {
            return false
        }

        currentDate = refreshedDate
        return true
    }
}
