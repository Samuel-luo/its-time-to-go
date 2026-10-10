import Foundation

enum RecurrenceKind: String, CaseIterable, Codable, Hashable, Identifiable, Sendable {
    case once
    case daily
    case weekly

    var id: Self { self }

    var title: String {
        switch self {
        case .once:
            "单次"
        case .daily:
            "每天"
        case .weekly:
            "每周"
        }
    }
}

struct CountdownEvent: Codable, Hashable, Identifiable, Sendable {
    var id: UUID
    var name: String
    var targetDate: Date
    var recurrence: RecurrenceKind
    var weekdays: Set<Int>
    var isEnabled: Bool
    var isDeleted: Bool
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        targetDate: Date,
        recurrence: RecurrenceKind = .once,
        weekdays: Set<Int> = [],
        isEnabled: Bool = true,
        isDeleted: Bool = false,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.targetDate = targetDate
        self.recurrence = recurrence
        self.weekdays = weekdays
        self.isEnabled = isEnabled
        self.isDeleted = isDeleted
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    func nextOccurrence(
        after date: Date,
        calendar: Calendar = .autoupdatingCurrent
    ) -> Date? {
        guard isEnabled, !isDeleted else { return nil }

        switch recurrence {
        case .once:
            return targetDate >= date ? targetDate : nil

        case .daily:
            let components = calendar.dateComponents([.hour, .minute, .second], from: targetDate)
            return calendar.nextDate(
                after: date.addingTimeInterval(-1),
                matching: components,
                matchingPolicy: .nextTime,
                repeatedTimePolicy: .first,
                direction: .forward
            )

        case .weekly:
            guard !weekdays.isEmpty else { return nil }

            let time = calendar.dateComponents([.hour, .minute, .second], from: targetDate)
            return weekdays.compactMap { weekday in
                var components = time
                components.weekday = weekday
                return calendar.nextDate(
                    after: date.addingTimeInterval(-1),
                    matching: components,
                    matchingPolicy: .nextTime,
                    repeatedTimePolicy: .first,
                    direction: .forward
                )
            }.min()
        }
    }
}
