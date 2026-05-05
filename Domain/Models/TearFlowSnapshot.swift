import Foundation

struct TearFlowSnapshot: Equatable {
    let currentDate: Date
    let trackingStartDate: Date?
    let currentPageDate: Date?
    let pendingCount: Int
    let status: TearFlowStatus
    let canTear: Bool
}

enum TearFlowStatus: Equatable {
    case unavailable
    case idle
    case catchUp
    case pendingToday
    case completedToday
}

struct TearCompletion: Equatable {
    let pageDate: Date
    let dayKey: String
    let source: TearPageRecordSource
    let tornAt: Date
    let isCompletingToday: Bool
    let completedPageCount: Int
    let remainingPendingCount: Int
}

enum TearFlowError: Error, Equatable {
    case missingState
    case noPendingPage
    case duplicatePage(String)
    case futurePage
}
