import Foundation
import SwiftData

struct AppModelContainerResult {
    let container: ModelContainer
    let warningMessage: String?
    let storageMode: AppModelContainerStorageMode

    var allowsUserWrites: Bool {
        storageMode == .persistent
    }
}

enum AppModelContainerStorageMode: Equatable {
    case persistent
    case volatileReadOnly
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
        applicationSupportDirectory: URL? = nil,
        persistentContainerProvider: () throws -> ModelContainer = {
            try AppModelContainerFactory.makeContainer(isStoredInMemoryOnly: false)
        },
        fallbackContainerProvider: () throws -> ModelContainer = {
            try AppModelContainerFactory.makeContainer(isStoredInMemoryOnly: true)
        }
    ) -> AppModelContainerResult {
        do {
            try ensureApplicationSupportDirectoryExists(
                fileManager: fileManager,
                applicationSupportDirectory: applicationSupportDirectory
            )

            let container = try persistentContainerProvider()
            return AppModelContainerResult(
                container: container,
                warningMessage: nil,
                storageMode: .persistent
            )
        } catch {
            let persistentError = error

            do {
                let fallbackContainer = try fallbackContainerProvider()
                return AppModelContainerResult(
                    container: fallbackContainer,
                    warningMessage: "数据存储暂时不可用。为避免数据丢失，本次启动已进入只读保护模式。原因：\(persistentError.localizedDescription)",
                    storageMode: .volatileReadOnly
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

    static func makeContainer(isStoredInMemoryOnly: Bool) throws -> ModelContainer {
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: isStoredInMemoryOnly)
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    private static func defaultApplicationSupportDirectory(fileManager: FileManager) throws -> URL {
        guard let directory = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            throw CocoaError(.fileNoSuchFile)
        }

        return directory
    }
}
