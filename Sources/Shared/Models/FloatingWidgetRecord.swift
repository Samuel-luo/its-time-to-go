import Foundation

struct WidgetFrame: Codable, Hashable, Sendable {
    var x: Double
    var y: Double
    var width: Double
    var height: Double

    /// Baseline used when scaling the card's text.
    static let defaultSize = WidgetFrame(x: 0, y: 0, width: 280, height: 160)
    /// Smallest size a floating widget can be resized to; new widgets start here.
    static let minimumSize = WidgetFrame(x: 0, y: 0, width: 180, height: 110)
}

enum FloatingChromeKind: String, CaseIterable, Codable, Hashable, Identifiable, Sendable {
    case liquidGlass
    case blur
    case solid

    var id: Self { self }

    var title: String {
        switch self {
        case .liquidGlass:
            "液态玻璃"
        case .blur:
            "模糊"
        case .solid:
            "纯色"
        }
    }

    var detail: String {
        switch self {
        case .liquidGlass:
            "和应用坞一样的玻璃材质。背景颜色和透明度会染在上面。"
        case .blur:
            "模糊小组件背后的画面，半径越大越看不清后面。"
        case .solid:
            "使用纯色背景，不模糊背后的内容。"
        }
    }

    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = FloatingChromeKind(rawValue: raw) ?? .liquidGlass
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

struct WidgetColor: Codable, Hashable, Sendable {
    var red: Double
    var green: Double
    var blue: Double
    var opacity: Double

    init(red: Double, green: Double, blue: Double, opacity: Double = 1) {
        self.red = red
        self.green = green
        self.blue = blue
        self.opacity = opacity
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        red = try container.decode(Double.self, forKey: .red)
        green = try container.decode(Double.self, forKey: .green)
        blue = try container.decode(Double.self, forKey: .blue)
        opacity = try container.decodeIfPresent(Double.self, forKey: .opacity) ?? 1
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(red, forKey: .red)
        try container.encode(green, forKey: .green)
        try container.encode(blue, forKey: .blue)
        try container.encode(opacity, forKey: .opacity)
    }

    var relativeLuminance: Double {
        func channel(_ value: Double) -> Double {
            let clamped = min(max(value, 0), 1)
            return clamped <= 0.04045
                ? clamped / 12.92
                : pow((clamped + 0.055) / 1.055, 2.4)
        }

        return 0.2126 * channel(red) + 0.7152 * channel(green) + 0.0722 * channel(blue)
    }

    private enum CodingKeys: String, CodingKey {
        case red
        case green
        case blue
        case opacity
    }
}

struct FloatingWidgetStyle: Codable, Hashable, Sendable {
    var chrome: FloatingChromeKind
    var backgroundColor: WidgetColor
    var colorOpacity: Double
    var blurRadius: Double
    var textColor: WidgetColor?

    static let standard = FloatingWidgetStyle(
        chrome: .liquidGlass,
        backgroundColor: WidgetColor(red: 0.45, green: 0.62, blue: 0.95),
        colorOpacity: 0,
        blurRadius: 18,
        textColor: nil
    )
}

extension FloatingWidgetStyle {
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        chrome = try container.decodeIfPresent(FloatingChromeKind.self, forKey: .chrome) ?? .liquidGlass
        backgroundColor = try container.decodeIfPresent(WidgetColor.self, forKey: .backgroundColor)
            ?? WidgetColor(red: 0.45, green: 0.62, blue: 0.95)
        colorOpacity = try container.decodeIfPresent(Double.self, forKey: .colorOpacity) ?? 0
        blurRadius = try container.decodeIfPresent(Double.self, forKey: .blurRadius) ?? 18
        textColor = try container.decodeIfPresent(WidgetColor.self, forKey: .textColor)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(chrome, forKey: .chrome)
        try container.encode(backgroundColor, forKey: .backgroundColor)
        try container.encode(colorOpacity, forKey: .colorOpacity)
        try container.encode(blurRadius, forKey: .blurRadius)
        try container.encodeIfPresent(textColor, forKey: .textColor)
    }

    private enum CodingKeys: String, CodingKey {
        case chrome
        case backgroundColor
        case colorOpacity
        case blurRadius
        case textColor
    }
}

struct FloatingWidgetRecord: Codable, Hashable, Identifiable, Sendable {
    var id: UUID
    var eventID: UUID
    var frame: WidgetFrame
    var isVisible: Bool
    var style: FloatingWidgetStyle

    init(
        id: UUID = UUID(),
        eventID: UUID,
        frame: WidgetFrame = .defaultSize,
        isVisible: Bool = true,
        style: FloatingWidgetStyle = .standard
    ) {
        self.id = id
        self.eventID = eventID
        self.frame = frame
        self.isVisible = isVisible
        self.style = style
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        eventID = try container.decode(UUID.self, forKey: .eventID)
        frame = try container.decodeIfPresent(WidgetFrame.self, forKey: .frame) ?? .defaultSize
        isVisible = try container.decodeIfPresent(Bool.self, forKey: .isVisible) ?? true
        style = try container.decodeIfPresent(FloatingWidgetStyle.self, forKey: .style) ?? .standard
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(eventID, forKey: .eventID)
        try container.encode(frame, forKey: .frame)
        try container.encode(isVisible, forKey: .isVisible)
        try container.encode(style, forKey: .style)
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case eventID
        case frame
        case isVisible
        case style
    }
}

struct SharedSnapshot: Codable, Sendable {
    var schemaVersion = 1
    var events: [CountdownEvent] = []
    var floatingWidgets: [FloatingWidgetRecord] = []

    private enum CodingKeys: String, CodingKey {
        case schemaVersion
        case events
        case floatingWidgets
    }

    init(
        schemaVersion: Int = 1,
        events: [CountdownEvent] = [],
        floatingWidgets: [FloatingWidgetRecord] = []
    ) {
        self.schemaVersion = schemaVersion
        self.events = events
        self.floatingWidgets = floatingWidgets
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try container.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 1

        let eventWrappers = (
            try? container.decodeIfPresent(
                [FailableDecodable<CountdownEvent>].self,
                forKey: .events
            )
        ) ?? []
        events = eventWrappers.compactMap(\.value)

        let widgetWrappers = (
            try? container.decodeIfPresent(
                [FailableDecodable<FloatingWidgetRecord>].self,
                forKey: .floatingWidgets
            )
        ) ?? []
        floatingWidgets = widgetWrappers.compactMap(\.value)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(schemaVersion, forKey: .schemaVersion)
        try container.encode(events, forKey: .events)
        try container.encode(floatingWidgets, forKey: .floatingWidgets)
    }
}

/// Keeps one malformed item from discarding the whole snapshot.
private struct FailableDecodable<Value: Decodable>: Decodable {
    let value: Value?

    init(from decoder: Decoder) throws {
        do {
            value = try Value(from: decoder)
        } catch {
            print("[ItsTimeToGo] dropped malformed \(Value.self): \(error)")
            value = nil
        }
    }
}
