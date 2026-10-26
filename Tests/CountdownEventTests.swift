import XCTest
@testable import ItsTimeToGo

final class CountdownEventTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    func testOneTimeEventEndsAfterTarget() throws {
        let target = try date("2026-10-10T18:00:00Z")
        let event = CountdownEvent(name: "下班", targetDate: target)

        XCTAssertEqual(
            event.nextOccurrence(after: try date("2026-10-10T17:00:00Z"), calendar: calendar),
            target
        )
        XCTAssertNil(
            event.nextOccurrence(after: try date("2026-10-10T19:00:00Z"), calendar: calendar)
        )
    }

    func testDailyEventMovesToNextDay() throws {
        let event = CountdownEvent(
            name: "下班",
            targetDate: try date("2026-10-10T18:00:00Z"),
            recurrence: .daily
        )

        XCTAssertEqual(
            event.nextOccurrence(after: try date("2026-10-10T19:00:00Z"), calendar: calendar),
            try date("2026-10-11T18:00:00Z")
        )
    }

    func testNonRecurringEventPhase() throws {
        let target = try date("2026-10-10T18:00:00Z")
        let event = CountdownEvent(name: "下班", targetDate: target)

        XCTAssertEqual(
            event.phase(after: try date("2026-10-10T17:00:00Z"), calendar: calendar),
            .scheduled(target)
        )
        XCTAssertEqual(
            event.phase(after: try date("2026-10-10T19:00:00Z"), calendar: calendar),
            .finished
        )
    }

    func testRecurringEventEndsThenAdvancesAfterGrace() throws {
        let target = try date("2026-10-10T18:00:00Z")
        let event = CountdownEvent(name: "下班", targetDate: target, recurrence: .daily)

        XCTAssertEqual(
            event.phase(after: try date("2026-10-10T19:00:00Z"), calendar: calendar),
            .roundEnded
        )

        let afterGrace = target.addingTimeInterval(RecurrenceKind.daily.endedRoundGrace + 60)
        XCTAssertEqual(
            event.phase(after: afterGrace, calendar: calendar),
            .scheduled(try date("2026-10-11T18:00:00Z"))
        )
    }

    func testWeeklyEventUsesSelectedWeekday() throws {
        let event = CountdownEvent(
            name: "周会",
            targetDate: try date("2026-10-12T09:00:00Z"),
            recurrence: .weekly,
            weekdays: [2]
        )

        XCTAssertEqual(
            event.nextOccurrence(after: try date("2026-10-13T09:00:00Z"), calendar: calendar),
            try date("2026-10-19T09:00:00Z")
        )
    }

    func testDeletedEventHasNoNextOccurrence() throws {
        let event = CountdownEvent(
            name: "已删除",
            targetDate: try date("2026-10-10T18:00:00Z"),
            isDeleted: true
        )

        XCTAssertNil(
            event.nextOccurrence(after: try date("2026-10-10T17:00:00Z"), calendar: calendar)
        )
    }

    func testExistingFloatingWidgetKeepsStandardStyle() throws {
        let id = UUID()
        let eventID = UUID()
        let json = """
        {
          "id": "\(id.uuidString)",
          "eventID": "\(eventID.uuidString)",
          "frame": { "x": 1, "y": 2, "width": 280, "height": 160 },
          "isVisible": true
        }
        """
        let record = try JSONDecoder().decode(
            FloatingWidgetRecord.self,
            from: Data(json.utf8)
        )

        XCTAssertEqual(record.id, id)
        XCTAssertEqual(record.style, .standard)
    }

    func testRemovedSystemChromeBecomesLiquidGlass() throws {
        let json = """
        {
          "id": "\(UUID().uuidString)",
          "eventID": "\(UUID().uuidString)",
          "frame": { "x": 0, "y": 0, "width": 280, "height": 160 },
          "style": {
            "chrome": "system",
            "backgroundColor": { "red": 0.1, "green": 0.2, "blue": 0.3, "opacity": 1 },
            "colorOpacity": 0.5,
            "blurRadius": 18
          }
        }
        """
        let record = try JSONDecoder().decode(FloatingWidgetRecord.self, from: Data(json.utf8))

        XCTAssertEqual(record.style.chrome, .liquidGlass)
        XCTAssertEqual(record.style.colorOpacity, 0.5)
    }

    func testFloatingWidgetStyleRoundTrip() throws {
        var record = FloatingWidgetRecord(eventID: UUID())
        record.style.chrome = .liquidGlass
        record.style.colorOpacity = 0.4
        record.style.blurRadius = 12

        let data = try JSONEncoder().encode(record)
        let decoded = try JSONDecoder().decode(FloatingWidgetRecord.self, from: data)

        XCTAssertEqual(decoded.style, record.style)
    }

    func testWidgetColorWithoutOpacityStaysOpaque() throws {
        let color = try JSONDecoder().decode(
            WidgetColor.self,
            from: Data(#"{"red":1,"green":0,"blue":0}"#.utf8)
        )
        XCTAssertEqual(color.opacity, 1)
    }

    private func date(_ value: String) throws -> Date {
        try XCTUnwrap(ISO8601DateFormatter().date(from: value))
    }
}
