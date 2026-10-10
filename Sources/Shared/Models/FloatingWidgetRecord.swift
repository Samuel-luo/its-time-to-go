import Foundation

struct WidgetFrame: Codable, Hashable, Sendable {
    var x: Double
    var y: Double
    var width: Double
    var height: Double

    static let defaultSize = WidgetFrame(x: 0, y: 0, width: 280, height: 160)
}

struct FloatingWidgetRecord: Codable, Hashable, Identifiable, Sendable {
    var id: UUID
    var eventID: UUID
    var frame: WidgetFrame
    var isVisible: Bool

    init(
        id: UUID = UUID(),
        eventID: UUID,
        frame: WidgetFrame = .defaultSize,
        isVisible: Bool = true
    ) {
        self.id = id
        self.eventID = eventID
        self.frame = frame
        self.isVisible = isVisible
    }
}

struct SharedSnapshot: Codable, Sendable {
    var schemaVersion = 1
    var events: [CountdownEvent] = []
    var floatingWidgets: [FloatingWidgetRecord] = []
}
