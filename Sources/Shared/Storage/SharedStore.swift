import Foundation

enum SharedStore {
    private static var appGroupIdentifier: String? {
        guard
            let identifier = Bundle.main.object(
                forInfoDictionaryKey: "AppGroupIdentifier"
            ) as? String,
            !identifier.contains("$(")
        else {
            return nil
        }
        return identifier
    }

    private static var storeURL: URL {
        if
            let appGroupIdentifier,
            let groupURL = FileManager.default.containerURL(
                forSecurityApplicationGroupIdentifier: appGroupIdentifier
            )
        {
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
        guard let data = try? Data(contentsOf: storeURL) else {
            print("[ItsTimeToGo] no snapshot file at \(storeURL.path)")
            return SharedSnapshot()
        }

        if let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            let rawEvents = (object["events"] as? [Any])?.count ?? -1
            let rawWidgets = (object["floatingWidgets"] as? [Any])?.count ?? -1
            print("[ItsTimeToGo] raw snapshot events=\(rawEvents) floatingWidgets=\(rawWidgets)")
        }

        do {
            return try decoder.decode(SharedSnapshot.self, from: data)
        } catch {
            print("[ItsTimeToGo] snapshot decode failed: \(error)")
            return SharedSnapshot()
        }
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
