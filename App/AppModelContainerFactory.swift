import Foundation
import SwiftData

struct AppModelContainerResult {
    let container: ModelContainer
    let warningMessage: String?
}

enum AppModelContainerFactory {
    static let schema = Schema([
        CalendarBook.self,
        UserCalendarState.self,
        TearPageRecord.self,
        Anniversary.self
    ])

    static func make(
        fileManager: FileManager = .default,
        applicationSupportDirectory: URL? = nil
    ) -> AppModelContainerResult {
        do {
            try ensureApplicationSupportDirectoryExists(
                fileManager: fileManager,
                applicationSupportDirectory: applicationSupportDirectory
            )

            let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
            let container = try ModelContainer(for: schema, configurations: [configuration])
            return AppModelContainerResult(container: container, warningMessage: nil)
        } catch {
            let persistentError = error

            do {
                let fallbackConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
                let fallbackContainer = try ModelContainer(for: schema, configurations: [fallbackConfiguration])
                return AppModelContainerResult(
                    container: fallbackContainer,
                    warningMessage: "本次启动已临时使用内存数据，重启后可能需要重新初始化。原因：\(persistentError.localizedDescription)"
                )
            } catch {
                fatalError("Failed to create persistent or in-memory model container: \(persistentError); fallback error: \(error)")
            }
        }
    }

    static func ensureApplicationSupportDirectoryExists(
        fileManager: FileManager = .default,
        applicationSupportDirectory: URL? = nil
    ) throws {
        let directory = try applicationSupportDirectory ?? defaultApplicationSupportDirectory(fileManager: fileManager)
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    private static func defaultApplicationSupportDirectory(fileManager: FileManager) throws -> URL {
        guard let directory = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            throw CocoaError(.fileNoSuchFile)
        }

        return directory
    }
}
