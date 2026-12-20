import AppKit
import SwiftUI

/// macOS draws a scroll edge divider under the toolbar that only shows while
/// hovering or scrolling. Hide it where we want a flat page.
struct HiddenTopScrollEdge: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            content.scrollEdgeEffectStyle(nil, for: .top)
        } else {
            content
        }
    }
}

struct EventListView: View {
    @ObservedObject var store: EventStore
    let panelManager: FloatingPanelManager

    @State private var editor: EventEditorSelection?
    @State private var eventPendingDeletion: CountdownEvent?
    @State private var now = Date.now

    var body: some View {
        content(now: now)
            .navigationTitle("事件")
            .task {
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(10))
                    now = .now
                }
            }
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
                    panelManager.synchronize()
                }
                eventPendingDeletion = nil
            }
        } message: {
            Text("关联的悬浮小组件会一并删除。")
        }
    }

    @ViewBuilder
    private func content(now: Date) -> some View {
        let active = store.activeEvents(at: now)
        let completed = store.completedEvents(at: now)

        if active.isEmpty && completed.isEmpty {
            ContentUnavailableView {
                Label("还没有事件", systemImage: "plus.circle")
            } description: {
                Text("添加一个时间点，然后将它显示在悬浮小组件中。")
            } actions: {
                Button("添加事件") {
                    editor = EventEditorSelection(event: nil)
                }
            }
        } else {
            ScrollView {
                LazyVStack(spacing: 0) {
                    if !active.isEmpty {
                        if !completed.isEmpty {
                            groupHeader("进行中")
                        }
                        ForEach(active) { event in
                            row(for: event, isCompleted: false)
                                .id("active-\(event.id)")
                        }
                    }

                    if !completed.isEmpty {
                        groupHeader("已完成")
                        ForEach(completed) { event in
                            row(for: event, isCompleted: true)
                                .id("completed-\(event.id)")
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 16)
            }
            .modifier(HiddenTopScrollEdge())
        }
    }

    /// Group titles and dividers are drawn explicitly instead of using `List`
    /// sections, which pin to the top and show separators on hover.
    private func groupHeader(_ title: String) -> some View {
        VStack(spacing: 0) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 6)
            Divider()
                .padding(.leading, 16)
        }
    }

    private func row(for event: CountdownEvent, isCompleted: Bool) -> some View {
        EventRow(
            event: event,
            isCompleted: isCompleted,
            onEdit: {
                editor = EventEditorSelection(event: event)
            },
            onDelete: {
                eventPendingDeletion = event
            }
        )
        .padding(.horizontal, 16)
        .contentShape(Rectangle())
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

private struct EventEditorSelection: Identifiable {
    let id = UUID()
    let event: CountdownEvent?
}

private struct EventRow: View {
    let event: CountdownEvent
    var isCompleted = false
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: iconName)
                .font(.title2)
                .foregroundStyle(iconColor)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 4) {
                Text(event.name)
                    .font(.headline)
                Text(isCompleted ? "已完成" : event.recurrence.title)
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

            Button(role: .destructive) {
                onDelete()
            } label: {
                Image(systemName: "trash")
            }
            .buttonStyle(.borderless)
            .frame(width: 28, height: 28)
            .help("删除事件")
        }
        .padding(.vertical, 6)
    }

    private var iconName: String {
        if isCompleted {
            return "checkmark.circle.fill"
        }
        return event.isEnabled ? "clock.fill" : "pause.circle"
    }

    private var iconColor: Color {
        if isCompleted {
            return .green
        }
        return event.isEnabled ? .accentColor : .secondary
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
