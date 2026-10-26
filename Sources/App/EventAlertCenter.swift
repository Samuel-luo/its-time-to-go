import AppKit
import SwiftUI

/// Watches event targets and presents a full-screen arrival moment.
@MainActor
final class EventAlertCenter {
    private let store: EventStore
    private var timer: Timer?
    private var lastAlertedTarget: [UUID: Date] = [:]
    private var queue: [CountdownEvent] = []
    private var panel: EventAlertPanel?

    init(store: EventStore) {
        self.store = store

        // Do not fire for events that were already in the past when the app
        // launched; only alert for arrivals that happen while it is running.
        let now = Date()
        for event in store.snapshot.events where event.targetDate <= now {
            lastAlertedTarget[event.id] = event.targetDate
        }

        let timer = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tick()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    /// Used by the app menu so the animation can be inspected without waiting.
    func preview() {
        let event = store.snapshot.events.first { $0.isEnabled && !$0.isDeleted }
            ?? CountdownEvent(name: "下班", targetDate: .now)

        if let panel {
            panel.orderOut(nil)
            panel.close()
            self.panel = nil
        }
        queue.removeAll()
        present(event)
    }

    private func tick() {
        let now = Date()
        var due: [CountdownEvent] = []

        for event in store.snapshot.events where event.isEnabled && !event.isDeleted {
            guard event.targetDate <= now else { continue }
            guard lastAlertedTarget[event.id] != event.targetDate else { continue }

            lastAlertedTarget[event.id] = event.targetDate

            // If the app was asleep for a long time, mark the arrival as seen
            // without flashing a stale alert.
            if now.timeIntervalSince(event.targetDate) < 30 {
                due.append(event)
            }
        }

        guard !due.isEmpty else { return }
        queue.append(contentsOf: due)
        presentNextIfNeeded()
    }

    private func presentNextIfNeeded() {
        guard panel == nil, !queue.isEmpty else { return }
        present(queue.removeFirst())
    }

    private func present(_ event: CountdownEvent) {
        guard let screen = screenUnderMouse() ?? NSScreen.main else { return }

        if #available(macOS 14.0, *) {
            NSApp.activate()
        } else {
            NSApp.activate(ignoringOtherApps: true)
        }

        let panel = EventAlertPanel(event: event, screen: screen) { [weak self] in
            self?.dismissCurrent()
        }
        self.panel = panel
        panel.makeKeyAndOrderFront(nil)
    }

    private func dismissCurrent() {
        panel?.orderOut(nil)
        panel?.close()
        panel = nil
        presentNextIfNeeded()
    }

    private func screenUnderMouse() -> NSScreen? {
        let location = NSEvent.mouseLocation
        return NSScreen.screens.first { $0.frame.contains(location) }
    }
}

@MainActor
final class EventAlertPanel: NSPanel {
    init(
        event: CountdownEvent,
        screen: NSScreen,
        onDismiss: @escaping () -> Void
    ) {
        super.init(
            contentRect: screen.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        level = .screenSaver
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        isMovable = false

        let hosting = NSHostingView(
            rootView: EventAlertView(event: event, onDismiss: onDismiss)
        )
        hosting.wantsLayer = true
        hosting.layer?.backgroundColor = NSColor.clear.cgColor
        contentView = hosting
        setFrame(screen.frame, display: true)
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}
