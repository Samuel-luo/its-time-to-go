import AppKit
import Combine

@MainActor
final class FloatingPanelManager: ObservableObject {
    private unowned let store: EventStore
    private var panels: [UUID: FloatingPanel] = [:]
    private var snapshotSubscription: AnyCancellable?

    init(store: EventStore) {
        self.store = store
        let snapshot = store.snapshot
        print(
            "[ItsTimeToGo] launch events=\(snapshot.events.count) "
                + "floatingWidgets=\(snapshot.floatingWidgets.count) "
                + "visible=\(snapshot.floatingWidgets.filter(\.isVisible).count)"
        )
        snapshotSubscription = store.$snapshot
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.synchronize()
            }
    }

    func addWidget(eventID: UUID) {
        store.addFloatingWidget(eventID: eventID, frame: nextDefaultFrame())
    }

    func synchronize(forceShow: Bool = false) {
        let records = store.snapshot.floatingWidgets
        let currentIDs = Set(records.map(\.id))

        for (id, panel) in panels where !currentIDs.contains(id) {
            panel.orderOut(nil)
            panel.close()
            panels[id] = nil
        }

        for record in records {
            let event = store.event(id: record.eventID)
            let panel = panels[record.id] ?? makePanel(record: record, event: event)
            panel.update(event: event, style: record.style)

            if record.isVisible {
                if forceShow || !panel.isVisible {
                    panel.setFrame(visibleFrame(for: record.frame), display: true)
                    panel.orderFrontRegardless()
                }
            } else {
                panel.orderOut(nil)
            }
        }
    }

    private func makePanel(
        record: FloatingWidgetRecord,
        event: CountdownEvent?
    ) -> FloatingPanel {
        let panel = FloatingPanel(
            record: record,
            event: event,
            onFrameCommit: { [weak self] frame in
                self?.store.updateFloatingWidgetFrame(id: record.id, frame: frame)
            },
            onSecondaryClick: { [weak self] _, _ in
                self?.handleSecondaryClick(recordID: record.id)
            }
        )
        panels[record.id] = panel
        return panel
    }

    /// Right-click removes a non-recurring (or deleted) widget, or advances a
    /// finished recurring widget to its next round.
    private func handleSecondaryClick(recordID: UUID) {
        guard
            let record = store.snapshot.floatingWidgets.first(where: { $0.id == recordID })
        else {
            return
        }

        guard let event = store.event(id: record.eventID) else {
            // The event no longer exists; the orphaned widget can be dismissed.
            store.removeFloatingWidget(id: recordID)
            return
        }

        if event.isDeleted {
            store.removeFloatingWidget(id: recordID)
            return
        }

        guard event.isEnabled else { return }

        switch event.recurrence {
        case .once:
            store.removeFloatingWidget(id: recordID)
        case .daily, .weekly:
            let now = Date.now
            guard
                event.targetDate <= now,
                event.nextOccurrence(after: now) != nil
            else {
                return
            }
            store.advanceRecurringEvent(id: event.id, now: now)
        }
    }

    private func nextDefaultFrame() -> WidgetFrame {
        let size = WidgetFrame.minimumSize
        guard let visibleFrame = NSScreen.main?.visibleFrame else {
            return size
        }

        let offset = CGFloat(store.snapshot.floatingWidgets.count % 6) * 24
        return WidgetFrame(
            x: visibleFrame.maxX - size.width - 32 - offset,
            y: visibleFrame.maxY - size.height - 32 - offset,
            width: size.width,
            height: size.height
        )
    }

    private func visibleFrame(for storedFrame: WidgetFrame) -> NSRect {
        let frame = NSRect(
            x: storedFrame.x,
            y: storedFrame.y,
            width: storedFrame.width,
            height: storedFrame.height
        )

        if NSScreen.screens.contains(where: { $0.visibleFrame.intersects(frame) }) {
            return frame
        }

        guard let screenFrame = NSScreen.main?.visibleFrame else {
            return frame
        }

        return NSRect(
            x: screenFrame.midX - frame.width / 2,
            y: screenFrame.midY - frame.height / 2,
            width: frame.width,
            height: frame.height
        )
    }
}
