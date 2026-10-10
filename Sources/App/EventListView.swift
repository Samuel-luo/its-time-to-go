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
                        EventRow(event: event)
                            .contentShape(Rectangle())
                            .onTapGesture(count: 2) {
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

            if !event.isEnabled {
                Text("已停用")
                    .foregroundStyle(.secondary)
            } else if let target = event.nextOccurrence(after: .now) {
                Text(
                    timerInterval: Date.now ... target,
                    countsDown: true,
                    showsHours: true
                )
                .font(.body.monospacedDigit())
            } else {
                Text("已结束")
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 6)
    }
}
