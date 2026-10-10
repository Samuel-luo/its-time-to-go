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

    private func date(_ value: String) throws -> Date {
        try XCTUnwrap(ISO8601DateFormatter().date(from: value))
    }
}
