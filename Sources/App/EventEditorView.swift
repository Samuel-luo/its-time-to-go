import SwiftUI

struct EventEditorView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var draft: CountdownEvent
    let isNewEvent: Bool
    let onSave: (CountdownEvent) -> Void

    init(event: CountdownEvent?, onSave: @escaping (CountdownEvent) -> Void) {
        let initialEvent = event ?? CountdownEvent(
            name: "",
            targetDate: Calendar.current.date(byAdding: .hour, value: 1, to: .now) ?? .now
        )
        _draft = State(initialValue: initialEvent)
        isNewEvent = event == nil
        self.onSave = onSave
    }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                TextField("事件名称", text: $draft.name, prompt: Text("例如：下班"))

                Picker("重复", selection: $draft.recurrence) {
                    ForEach(RecurrenceKind.allCases) { kind in
                        Text(kind.title).tag(kind)
                    }
                }

                DatePicker(
                    draft.recurrence == .once ? "日期与时间" : "时间",
                    selection: $draft.targetDate,
                    displayedComponents: draft.recurrence == .once
                        ? [.date, .hourAndMinute]
                        : [.hourAndMinute]
                )

                if draft.recurrence == .weekly {
                    weekdayPicker
                }

                Toggle("启用事件", isOn: $draft.isEnabled)
            }
            .formStyle(.grouped)

            Divider()

            HStack {
                Spacer()
                Button("取消") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button("保存") {
                    draft.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
                    onSave(draft)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(!canSave)
            }
            .padding()
        }
        .frame(width: 440, height: draft.recurrence == .weekly ? 400 : 310)
        .navigationTitle(isNewEvent ? "添加事件" : "编辑事件")
    }

    private var weekdayPicker: some View {
        LabeledContent("重复日期") {
            HStack(spacing: 6) {
                ForEach(Array(Calendar.current.veryShortWeekdaySymbols.enumerated()), id: \.offset) {
                    index,
                    symbol in
                    let weekday = index + 1
                    Button(symbol) {
                        if draft.weekdays.contains(weekday) {
                            draft.weekdays.remove(weekday)
                        } else {
                            draft.weekdays.insert(weekday)
                        }
                    }
                    .buttonStyle(.bordered)
                    .tint(draft.weekdays.contains(weekday) ? .accentColor : nil)
                }
            }
        }
    }

    private var canSave: Bool {
        !draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && (draft.recurrence != .weekly || !draft.weekdays.isEmpty)
    }
}
