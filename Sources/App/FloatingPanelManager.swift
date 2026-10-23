import AppKit

@MainActor
final class FloatingPanelManager: ObservableObject {
    private unowned let store: EventStore
    private var panels: [UUID: FloatingPanel] = [:]

    init(store: EventStore) {
        self.store = store
    }

    func addWidget(eventID: UUID) {
        store.addFloatingWidget(eventID: eventID, frame: nextDefaultFrame())
    }

    func synchronize() {
        let records = store.snapshot.floatingWidgets
        let currentIDs = Set(records.map(\.id))

        for (id, panel) in panels where !currentIDs.contains(id) {
            panel.close()
            panels[id] = nil
        }

        for record in records {
            let event = store.event(id: record.eventID)
            let panel = panels[record.id] ?? makePanel(record: record, event: event)
            panel.update(event: event, style: record.style)

            if record.isVisible {
                if !panel.isVisible {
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
        let panel = FloatingPanel(record: record, event: event) { [weak self] frame in
            self?.store.updateFloatingWidgetFrame(id: record.id, frame: frame)
        }
        panels[record.id] = panel
        return panel
    }

    private func nextDefaultFrame() -> WidgetFrame {
        let size = WidgetFrame.defaultSize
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
