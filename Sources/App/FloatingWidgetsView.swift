import SwiftUI

struct FloatingWidgetsView: View {
    @ObservedObject var store: EventStore
    let manager: FloatingPanelManager

    @State private var isAddingWidget = false

    var body: some View {
        Group {
            if store.snapshot.floatingWidgets.isEmpty {
                ContentUnavailableView {
                    Label("还没有悬浮小组件", systemImage: "rectangle.on.rectangle")
                } description: {
                    Text("悬浮小组件会显示在普通窗口上方，可以直接拖动并从右下角调整大小。")
                } actions: {
                    Button("添加悬浮小组件") {
                        isAddingWidget = true
                    }
                    .disabled(store.activeEvents.isEmpty)
                }
            } else {
                List {
                    ForEach(store.snapshot.floatingWidgets) { record in
                        FloatingWidgetRow(record: record, store: store)
                    }
                }
            }
        }
        .navigationTitle("悬浮小组件")
        .toolbar {
            ToolbarItem {
                Button {
                    isAddingWidget = true
                } label: {
                    Label("添加悬浮小组件", systemImage: "plus")
                }
                .disabled(store.activeEvents.isEmpty)
            }
        }
        .sheet(isPresented: $isAddingWidget) {
            FloatingWidgetPickerSheet(events: store.activeEvents) { eventID in
                manager.addWidget(eventID: eventID)
            }
        }
    }
}

private struct FloatingWidgetRow: View {
    let record: FloatingWidgetRecord
    @ObservedObject var store: EventStore

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "rectangle.on.rectangle")
                .font(.title2)
                .foregroundStyle(.tint)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 3) {
                Text(event?.isDeleted == true ? "事件已删除" : event?.name ?? "事件不可用")
                    .font(.headline)
                Text(record.isVisible ? "正在显示" : "已隐藏")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Picker(
                "关联事件",
                selection: Binding(
                    get: { record.eventID },
                    set: { store.setFloatingWidgetEvent(id: record.id, eventID: $0) }
                )
            ) {
                if let event, event.isDeleted {
                    Text("事件已删除").tag(event.id)
                }
                ForEach(store.activeEvents) { availableEvent in
                    Text(availableEvent.name).tag(availableEvent.id)
                }
            }
            .labelsHidden()
            .frame(width: 160)

            Toggle(
                "显示",
                isOn: Binding(
                    get: { record.isVisible },
                    set: {
                        store.setFloatingWidgetVisibility(
                            id: record.id,
                            isVisible: $0
                        )
                    }
                )
            )
            .toggleStyle(.switch)
            .labelsHidden()

            Button(role: .destructive) {
                store.removeFloatingWidget(id: record.id)
            } label: {
                Image(systemName: "trash")
            }
            .buttonStyle(.borderless)
            .help("删除悬浮小组件")
        }
        .padding(.vertical, 6)
    }

    private var event: CountdownEvent? {
        store.event(id: record.eventID)
    }
}

private struct FloatingWidgetPickerSheet: View {
    @Environment(\.dismiss) private var dismiss

    let events: [CountdownEvent]
    let onAdd: (UUID) -> Void

    @State private var selectedEventID: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("添加悬浮小组件")
                .font(.title2.bold())

            Picker("事件", selection: $selectedEventID) {
                Text("请选择").tag(UUID?.none)
                ForEach(events) { event in
                    Text(event.name).tag(Optional(event.id))
                }
            }

            Text("添加后可拖动整个组件移动位置，或拖动右下角调整大小。")
                .font(.callout)
                .foregroundStyle(.secondary)

            HStack {
                Spacer()
                Button("取消") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button("添加") {
                    if let selectedEventID {
                        onAdd(selectedEventID)
                    }
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(selectedEventID == nil)
            }
        }
        .padding(24)
        .frame(width: 420)
    }
}
