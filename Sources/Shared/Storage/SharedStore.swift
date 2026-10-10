import Foundation

enum SharedStore {
    static let appGroupIdentifier = "group.com.luoshuneng.ItsTimeToGo"

    private static var storeURL: URL {
        if let groupURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: appGroupIdentifier
        ) {
            return groupURL.appendingPathComponent("countdowns.json")
        }

        let fallbackDirectory = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        )[0].appendingPathComponent("ItsTimeToGo", isDirectory: true)

        return fallbackDirectory.appendingPathComponent("countdowns.json")
    }

    static func load() -> SharedSnapshot {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard
            let data = try? Data(contentsOf: storeURL),
            let snapshot = try? decoder.decode(SharedSnapshot.self, from: data)
        else {
            return SharedSnapshot()
        }
        return snapshot
    }

    static func save(_ snapshot: SharedSnapshot) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(snapshot)
        let url = storeURL
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try data.write(to: url, options: [.atomic])
    }
}
