import AppKit
import SwiftUI

struct EventListView: View {
    @ObservedObject var store: EventStore

    @State private var editor: EventEditorSelection?
    @State private var eventPendingDeletion: CountdownEvent?

    var body: some View {
        Group {
            if store.activeEvents.isEmpty {
                ContentUnavailableView {
                    Label("还没有事件", systemImage: "plus.circle")
                } description: {
                    Text("添加一个时间点，然后将它显示在桌面或悬浮小组件中。")
                } actions: {
                    Button("添加事件") {
                        editor = EventEditorSelection(event: nil)
                    }
                }
            } else {
                List {
                    ForEach(store.activeEvents) { event in
                        EventRow(event: event) {
                            editor = EventEditorSelection(event: event)
                        }
                            .contextMenu {
                                Button("编辑") {
                                    editor = EventEditorSelection(event: event)
                                }
                                Divider()
                                Button("删除", role: .destructive) {
                                    eventPendingDeletion = event
                                }
                            }
                    }
                }
            }
        }
        .navigationTitle("事件")
        .toolbar {
            ToolbarItem {
                Button {
                    editor = EventEditorSelection(event: nil)
                } label: {
                    Label("添加事件", systemImage: "plus")
                }
            }
        }
        .sheet(item: $editor) { selection in
            EventEditorView(event: selection.event) { event in
                store.upsert(event)
            }
        }
        .alert(
            "删除“\(eventPendingDeletion?.name ?? "")”？",
            isPresented: Binding(
                get: { eventPendingDeletion != nil },
                set: { if !$0 { eventPendingDeletion = nil } }
            )
        ) {
            Button("取消", role: .cancel) {
                eventPendingDeletion = nil
            }
            Button("删除", role: .destructive) {
                if let eventPendingDeletion {
                    store.deleteEvent(id: eventPendingDeletion.id)
                }
                eventPendingDeletion = nil
            }
        } message: {
            Text("关联的桌面和悬浮小组件会保留，并统一显示“事件已删除”。")
        }
    }
}

private struct EventEditorSelection: Identifiable {
    let id = UUID()
    let event: CountdownEvent?
}

private struct EventRow: View {
    let event: CountdownEvent
    let onEdit: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: event.isEnabled ? "clock.fill" : "pause.circle")
                .font(.title2)
                .foregroundStyle(event.isEnabled ? Color.accentColor : .secondary)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 4) {
                Text(event.name)
                    .font(.headline)
                Text(event.recurrence.title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(event.targetDate, format: scheduledTimeFormat)
                .font(.body.monospacedDigit())
                .foregroundStyle(.secondary)

            EditIconButton(action: onEdit)
                .frame(width: 28, height: 28)
                .help("编辑")
        }
        .padding(.vertical, 6)
    }

    private var scheduledTimeFormat: Date.FormatStyle {
        event.recurrence == .once
            ? .dateTime.month().day().hour().minute()
            : .dateTime.hour().minute()
    }
}

struct EditIconButton: NSViewRepresentable {
    var action: () -> Void

    func makeNSView(context: Context) -> EditIconControl {
        let control = EditIconControl()
        control.onClick = action
        return control
    }

    func updateNSView(_ nsView: EditIconControl, context: Context) {
        nsView.onClick = action
    }
}

final class EditIconControl: NSView {
    var onClick: () -> Void = {}
    private var isHovered = false

    override var intrinsicContentSize: NSSize {
        NSSize(width: 28, height: 28)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(
            NSTrackingArea(
                rect: bounds,
                options: [.mouseEnteredAndExited, .mouseMoved, .activeAlways, .inVisibleRect],
                owner: self
            )
        )
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .pointingHand)
    }

    override func mouseEntered(with event: NSEvent) {
        isHovered = true
        showHandCursor()
        needsDisplay = true
    }

    override func mouseMoved(with event: NSEvent) {
        showHandCursor()
    }

    override func mouseExited(with event: NSEvent) {
        isHovered = false
        NSCursor.arrow.set()
        needsDisplay = true
    }

    override func mouseDown(with event: NSEvent) {
        onClick()
    }

    private func showHandCursor() {
        NSCursor.pointingHand.set()
        DispatchQueue.main.async { [weak self] in
            guard let self, self.isHovered else { return }
            NSCursor.pointingHand.set()
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        if isHovered {
            NSColor.controlAccentColor.withAlphaComponent(0.14).setFill()
            NSBezierPath(roundedRect: bounds, xRadius: 6, yRadius: 6).fill()
        }

        let configuration = NSImage.SymbolConfiguration(pointSize: 14, weight: .medium)
        guard
            let image = NSImage(systemSymbolName: "square.and.pencil", accessibilityDescription: "编辑")?
                .withSymbolConfiguration(configuration)
        else {
            return
        }

        let side: CGFloat = 16
        image.draw(
            in: NSRect(
                x: (bounds.width - side) / 2,
                y: (bounds.height - side) / 2,
                width: side,
                height: side
            )
        )
    }
}
