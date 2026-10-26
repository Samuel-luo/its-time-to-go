import SwiftUI

@MainActor
final class EventStore: ObservableObject {
    @Published private(set) var snapshot: SharedSnapshot
    @Published var errorMessage: String?

    private var automaticAdvanceTimer: Timer?

    init() {
        snapshot = SharedStore.load()
        advanceExpiredRecurringEvents()
        automaticAdvanceTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.advanceExpiredRecurringEvents()
            }
        }
    }

    var activeEvents: [CountdownEvent] {
        activeEvents(at: .now)
    }

    func activeEvents(at date: Date) -> [CountdownEvent] {
        snapshot.events
            .filter { !$0.isDeleted && !isCompleted($0, at: date) }
            .sorted { $0.createdAt < $1.createdAt }
    }

    func completedEvents(at date: Date) -> [CountdownEvent] {
        snapshot.events
            .filter { !$0.isDeleted && isCompleted($0, at: date) }
            .sorted { $0.targetDate > $1.targetDate }
    }

    func isCompleted(_ event: CountdownEvent, at date: Date) -> Bool {
        event.isEnabled
            && event.recurrence == .once
            && event.targetDate <= date
    }

    func event(id: UUID) -> CountdownEvent? {
        snapshot.events.first { $0.id == id }
    }

    func upsert(_ event: CountdownEvent) {
        var next = snapshot
        var updatedEvent = event
        updatedEvent.updatedAt = .now
        if
            updatedEvent.recurrence != .once,
            updatedEvent.isEnabled,
            let target = updatedEvent.nextOccurrence(after: .now)
        {
            updatedEvent.targetDate = target
        }

        if let index = next.events.firstIndex(where: { $0.id == event.id }) {
            next.events[index] = updatedEvent
        } else {
            next.events.append(updatedEvent)
        }
        commit(next)
    }

    /// Advances a recurring event to its next cycle (same time next period).
    func advanceRecurringEvent(id: UUID, now: Date = .now) {
        guard let index = snapshot.events.firstIndex(where: { $0.id == id }) else {
            return
        }
        let event = snapshot.events[index]
        guard
            event.isEnabled,
            !event.isDeleted,
            event.recurrence != .once,
            let target = event.nextOccurrence(after: now)
        else {
            return
        }

        var next = snapshot
        next.events[index].targetDate = target
        next.events[index].updatedAt = now
        commit(next)
    }

    /// Recurring rounds auto-advance after 10% of their cycle has elapsed.
    func advanceExpiredRecurringEvents(now: Date = .now) {
        var next = snapshot
        var changed = false

        for index in next.events.indices {
            let event = next.events[index]
            guard
                event.isEnabled,
                !event.isDeleted,
                event.recurrence != .once,
                event.targetDate <= now,
                now >= event.targetDate.addingTimeInterval(event.recurrence.endedRoundGrace),
                let target = event.nextOccurrence(after: now)
            else {
                continue
            }

            next.events[index].targetDate = target
            next.events[index].updatedAt = now
            changed = true
        }

        if changed {
            commit(next)
        }
    }

    func deleteEvent(id: UUID) {
        guard let index = snapshot.events.firstIndex(where: { $0.id == id }) else {
            return
        }

        var next = snapshot
        next.events[index].isDeleted = true
        next.events[index].updatedAt = .now
        next.floatingWidgets.removeAll { $0.eventID == id }
        commit(next)
    }

    func addFloatingWidget(eventID: UUID, frame: WidgetFrame) {
        var next = snapshot
        next.floatingWidgets.append(
            FloatingWidgetRecord(eventID: eventID, frame: frame)
        )
        commit(next)
    }

    func setFloatingWidgetVisibility(id: UUID, isVisible: Bool) {
        guard let index = snapshot.floatingWidgets.firstIndex(where: { $0.id == id }) else {
            return
        }

        var next = snapshot
        next.floatingWidgets[index].isVisible = isVisible
        commit(next)
    }

    func setFloatingWidgetEvent(id: UUID, eventID: UUID) {
        guard let index = snapshot.floatingWidgets.firstIndex(where: { $0.id == id }) else {
            return
        }

        var next = snapshot
        next.floatingWidgets[index].eventID = eventID
        commit(next)
    }

    func updateFloatingWidgetStyle(id: UUID, style: FloatingWidgetStyle) {
        guard let index = snapshot.floatingWidgets.firstIndex(where: { $0.id == id }) else {
            return
        }

        var next = snapshot
        next.floatingWidgets[index].style = style
        commit(next)
    }

    func updateFloatingWidgetFrame(id: UUID, frame: WidgetFrame) {
        guard let index = snapshot.floatingWidgets.firstIndex(where: { $0.id == id }) else {
            return
        }

        var next = snapshot
        next.floatingWidgets[index].frame = frame
        commit(next)
    }

    func removeFloatingWidget(id: UUID) {
        var next = snapshot
        next.floatingWidgets.removeAll { $0.id == id }
        commit(next)
    }

    private func commit(_ next: SharedSnapshot) {
        do {
            try SharedStore.save(next)
            snapshot = next
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
