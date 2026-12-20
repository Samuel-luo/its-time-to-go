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

    var cycleDuration: TimeInterval? {
        switch self {
        case .once:
            nil
        case .daily:
            24 * 60 * 60
        case .weekly:
            7 * 24 * 60 * 60
        }
    }

    /// A recurring round stays in the "ended" state for 10% of its cycle,
    /// then advances automatically. A click can advance it earlier.
    var endedRoundGrace: TimeInterval {
        (cycleDuration ?? 0) * 0.1
    }
}

enum RoundPhase: Equatable, Sendable {
    case scheduled(Date)
    case roundEnded
    case finished
    case inactive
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

    /// The current round is the stored `targetDate`. Recurring events keep
    /// showing "本轮已结束" for `endedRoundGrace`, then fall through to the
    /// next occurrence; non-recurring events are finished once the target passes.
    func phase(
        after date: Date,
        calendar: Calendar = .autoupdatingCurrent
    ) -> RoundPhase {
        guard isEnabled, !isDeleted else { return .inactive }

        switch recurrence {
        case .once:
            return targetDate > date ? .scheduled(targetDate) : .finished

        case .daily, .weekly:
            if targetDate > date {
                return .scheduled(targetDate)
            }
            if date < targetDate.addingTimeInterval(recurrence.endedRoundGrace) {
                return .roundEnded
            }
            guard let next = nextOccurrence(after: date, calendar: calendar) else {
                return .finished
            }
            return .scheduled(next)
        }
    }
}
