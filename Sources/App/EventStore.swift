import SwiftUI
import WidgetKit

@MainActor
final class EventStore: ObservableObject {
    @Published private(set) var snapshot: SharedSnapshot
    @Published var errorMessage: String?

    init() {
        snapshot = SharedStore.load()
    }

    var activeEvents: [CountdownEvent] {
        snapshot.events
            .filter { !$0.isDeleted }
            .sorted { $0.createdAt < $1.createdAt }
    }

    func event(id: UUID) -> CountdownEvent? {
        snapshot.events.first { $0.id == id }
    }

    func upsert(_ event: CountdownEvent) {
        var next = snapshot
        var updatedEvent = event
        updatedEvent.updatedAt = .now

        if let index = next.events.firstIndex(where: { $0.id == event.id }) {
            next.events[index] = updatedEvent
        } else {
            next.events.append(updatedEvent)
        }
        commit(next)
    }

    func deleteEvent(id: UUID) {
        guard let index = snapshot.events.firstIndex(where: { $0.id == id }) else {
            return
        }

        var next = snapshot
        next.events[index].isDeleted = true
        next.events[index].updatedAt = .now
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
        commit(next, reloadWidgets: false)
    }

    func updateFloatingWidgetFrame(id: UUID, frame: WidgetFrame) {
        guard let index = snapshot.floatingWidgets.firstIndex(where: { $0.id == id }) else {
            return
        }

        var next = snapshot
        next.floatingWidgets[index].frame = frame
        commit(next, reloadWidgets: false)
    }

    func removeFloatingWidget(id: UUID) {
        var next = snapshot
        next.floatingWidgets.removeAll { $0.id == id }
        commit(next)
    }

    private func commit(_ next: SharedSnapshot, reloadWidgets: Bool = true) {
        do {
            try SharedStore.save(next)
            snapshot = next
            errorMessage = nil
            if reloadWidgets {
                WidgetCenter.shared.reloadAllTimelines()
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
