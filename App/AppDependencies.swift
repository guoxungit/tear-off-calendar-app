import Foundation

@MainActor
final class AppDependencies: ObservableObject {
    let dateProvider: DateProviding
    let bootstrapper: CalendarBootstrapper
    let stateQueryService: CalendarStateQueryService
    let dayContentService: DayContentService
    let featuredAnniversaryService: FeaturedAnniversaryService
    let tearFlowService: TearFlowService

    init(
        dateProvider: DateProviding = SystemDateProvider(),
        bootstrapper: CalendarBootstrapper? = nil,
        stateQueryService: CalendarStateQueryService = CalendarStateQueryService(),
        dayContentService: DayContentService = DayContentService(),
        featuredAnniversaryService: FeaturedAnniversaryService = FeaturedAnniversaryService(),
        tearFlowService: TearFlowService = TearFlowService()
    ) {
        self.dateProvider = dateProvider
        self.bootstrapper = bootstrapper ?? CalendarBootstrapper()
        self.stateQueryService = stateQueryService
        self.dayContentService = dayContentService
        self.featuredAnniversaryService = featuredAnniversaryService
        self.tearFlowService = tearFlowService
    }
}
