import AppKit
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

                if draft.recurrence == .once {
                    LabeledContent("日期") {
                        DatePickerField(date: $draft.targetDate)
                    }
                }

                LabeledContent("时间") {
                    TimePickerField(date: $draft.targetDate)
                }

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
        .frame(width: 440, height: editorHeight)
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

    private var editorHeight: CGFloat {
        switch draft.recurrence {
        case .once:
            360
        case .daily:
            320
        case .weekly:
            400
        }
    }

    private var canSave: Bool {
        !draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && (draft.recurrence != .weekly || !draft.weekdays.isEmpty)
    }
}

private struct DatePickerField: View {
    @Binding var date: Date
    @State private var isPresented = false

    var body: some View {
        Button {
            isPresented = true
        } label: {
            HStack(spacing: 8) {
                Text(date, format: .dateTime.year().month().day())
                    .monospacedDigit()
                Image(systemName: "calendar")
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background {
                RoundedRectangle(cornerRadius: 6)
                    .strokeBorder(Color(nsColor: .separatorColor))
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("选择日期")
        .popover(isPresented: $isPresented, arrowEdge: .bottom) {
            DatePickerPopover(date: $date, isPresented: $isPresented)
        }
    }
}

private struct DatePickerPopover: View {
    @Binding var date: Date
    @Binding var isPresented: Bool
    @State private var year: Int
    @State private var month: Int
    @State private var day: Int
    private let years: [Int]

    init(date: Binding<Date>, isPresented: Binding<Bool>) {
        _date = date
        _isPresented = isPresented
        let calendar = Calendar.current
        let year = calendar.component(.year, from: date.wrappedValue)
        let month = calendar.component(.month, from: date.wrappedValue)
        let day = calendar.component(.day, from: date.wrappedValue)
        _year = State(initialValue: year)
        _month = State(initialValue: month)
        _day = State(initialValue: day)
        let currentYear = calendar.component(.year, from: .now)
        years = Array(min(currentYear - 20, year) ... max(currentYear + 30, year))
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 4) {
                columnCaption("年")
                columnCaption("月")
                columnCaption("日")
            }

            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.accentColor.opacity(0.14))
                    .frame(height: 34)
                    .allowsHitTesting(false)

                HStack(spacing: 4) {
                    TimeColumn(values: years, selection: $year)
                        .frame(width: 72, height: 204)
                    TimeColumn(values: Array(1 ... 12), selection: $month)
                        .frame(width: 72, height: 204)
                    TimeColumn(values: dayValues, selection: daySelection)
                        .frame(width: 72, height: 204)
                }
            }

            HStack {
                Button("今天") {
                    let now = Date.now
                    let calendar = Calendar.current
                    year = calendar.component(.year, from: now)
                    month = calendar.component(.month, from: now)
                    day = calendar.component(.day, from: now)
                }
                .buttonStyle(.link)

                Spacer()

                Button("确定") {
                    date = replacingDate(of: date, year: year, month: month, day: resolvedDay)
                    isPresented = false
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
        }
        .padding(12)
        .frame(width: 248)
    }

    private var dayValues: [Int] {
        Array(1 ... dayCount(year: year, month: month))
    }

    private var resolvedDay: Int {
        min(day, dayValues.count)
    }

    private var daySelection: Binding<Int> {
        Binding(
            get: { resolvedDay },
            set: { day = $0 }
        )
    }

    private func columnCaption(_ title: String) -> some View {
        Text(title)
            .font(.caption)
            .foregroundStyle(.secondary)
            .frame(width: 72)
    }

    private func dayCount(year: Int, month: Int) -> Int {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = 1
        let calendar = Calendar.current
        guard
            let monthDate = calendar.date(from: components),
            let range = calendar.range(of: .day, in: .month, for: monthDate)
        else {
            return 31
        }
        return range.count
    }

    private func replacingDate(of date: Date, year: Int, month: Int, day: Int) -> Date {
        var components = Calendar.current.dateComponents([.hour, .minute], from: date)
        components.year = year
        components.month = month
        components.day = day
        return Calendar.current.date(from: components) ?? date
    }
}

private struct TimePickerField: View {
    @Binding var date: Date
    @State private var isPresented = false

    var body: some View {
        Button {
            isPresented = true
        } label: {
            HStack(spacing: 8) {
                Text(date, format: .dateTime.hour().minute())
                    .monospacedDigit()
                Image(systemName: "clock")
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background {
                RoundedRectangle(cornerRadius: 6)
                    .strokeBorder(Color(nsColor: .separatorColor))
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("选择时间")
        .popover(isPresented: $isPresented, arrowEdge: .bottom) {
            TimePickerPopover(date: $date, isPresented: $isPresented)
        }
    }
}

private struct TimePickerPopover: View {
    @Binding var date: Date
    @Binding var isPresented: Bool
    @State private var hour: Int
    @State private var minute: Int

    init(date: Binding<Date>, isPresented: Binding<Bool>) {
        _date = date
        _isPresented = isPresented
        let calendar = Calendar.current
        _hour = State(initialValue: calendar.component(.hour, from: date.wrappedValue))
        _minute = State(initialValue: calendar.component(.minute, from: date.wrappedValue))
    }

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.accentColor.opacity(0.14))
                    .frame(height: 34)
                    .allowsHitTesting(false)

                HStack(spacing: 4) {
                    TimeColumn(values: Array(0 ..< 24), selection: $hour)
                        .frame(width: 72, height: 204)
                    TimeColumn(values: Array(0 ..< 60), selection: $minute)
                        .frame(width: 72, height: 204)
                }
            }

            HStack {
                Button("现在") {
                    let now = Date.now
                    hour = Calendar.current.component(.hour, from: now)
                    minute = Calendar.current.component(.minute, from: now)
                }
                .buttonStyle(.link)

                Spacer()

                Button("确定") {
                    date = replacingTime(of: date, hour: hour, minute: minute)
                    isPresented = false
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
        }
        .padding(12)
        .frame(width: 220)
    }

    private func replacingTime(of date: Date, hour: Int, minute: Int) -> Date {
        var components = Calendar.current.dateComponents([.year, .month, .day], from: date)
        components.hour = hour
        components.minute = minute
        return Calendar.current.date(from: components) ?? date
    }
}

private struct TimeColumn: NSViewRepresentable {
    let values: [Int]
    @Binding var selection: Int

    func makeCoordinator() -> Coordinator {
        Coordinator(selection: selection)
    }

    func makeNSView(context: Context) -> TimeColumnScrollView {
        let view = TimeColumnScrollView()
        view.frame = NSRect(x: 0, y: 0, width: 72, height: 204)
        view.onSelect = { value in
            guard context.coordinator.selection != value else { return }
            context.coordinator.selection = value
            selection = value
        }
        view.setValues(values, selected: selection)
        return view
    }

    func updateNSView(_ view: TimeColumnScrollView, context: Context) {
        view.onSelect = { value in
            guard context.coordinator.selection != value else { return }
            context.coordinator.selection = value
            selection = value
        }
        if view.isUserScrolling || view.isAnimating {
            return
        }
        if context.coordinator.selection != selection {
            context.coordinator.selection = selection
            view.scrollTo(selection, animated: view.hasAligned)
        }
        view.setValues(values, selected: context.coordinator.selection)
    }

    final class Coordinator {
        var selection: Int

        init(selection: Int) {
            self.selection = selection
        }
    }
}

private final class TimeColumnScrollView: NSScrollView {
    var onSelect: (Int) -> Void = { _ in }
    private(set) var isUserScrolling = false
    private(set) var hasAligned = false
    var isAnimating: Bool { animatingTo != nil }

    private let rowHeight: CGFloat = 34
    private var values: [Int] = []
    private var selectedValue = 0
    private var animatingTo: Int?
    private var snapWork: DispatchWorkItem?
    private let document = TimeColumnDocument()

    override var isOpaque: Bool { false }
    override var intrinsicContentSize: NSSize { NSSize(width: 72, height: 204) }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        drawsBackground = false
        borderType = .noBorder
        hasVerticalScroller = false
        hasHorizontalScroller = false
        automaticallyAdjustsContentInsets = false
        contentInsets = NSEdgeInsets()
        verticalLineScroll = rowHeight
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor

        let clipView = ClearClipView()
        clipView.drawsBackground = false
        contentView = clipView
        documentView = document
        contentView.postsBoundsChangedNotifications = true
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(boundsChanged(_:)),
            name: NSView.boundsDidChangeNotification,
            object: contentView
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(liveScrollEnded(_:)),
            name: NSScrollView.didEndLiveScrollNotification,
            object: self
        )
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    func setValues(_ values: [Int], selected: Int) {
        let valuesChanged = self.values != values
        self.values = values
        selectedValue = selected
        document.values = values
        document.rowHeight = rowHeight
        if !isUserScrolling, animatingTo == nil {
            document.centeredValue = selected
        }
        if valuesChanged || !hasAligned {
            needsLayout = true
        }
    }

    func scrollTo(_ value: Int, animated: Bool) {
        guard values.contains(value) else { return }
        selectedValue = value
        document.centeredValue = value
        document.needsDisplay = true
        guard hasAligned, bounds.height > 0 else {
            needsLayout = true
            return
        }
        let target = offset(for: value)
        guard abs(contentView.bounds.origin.y - target) > 0.5 else { return }
        if animated {
            animatingTo = value
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.22
                context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                contentView.animator().setBoundsOrigin(NSPoint(x: 0, y: target))
            } completionHandler: { [weak self] in
                Task { @MainActor in
                    guard let self, self.animatingTo == value else { return }
                    self.animatingTo = nil
                    self.setOffset(target)
                }
            }
        } else {
            setOffset(target)
        }
    }

    func selectFromClick(_ value: Int) {
        snapWork?.cancel()
        isUserScrolling = false
        animatingTo = nil
        onSelect(value)
        scrollTo(value, animated: true)
    }

    override func layout() {
        super.layout()
        let width = bounds.width
        let height = bounds.height
        guard width > 0, height > 0, !values.isEmpty else { return }

        automaticallyAdjustsContentInsets = false
        contentInsets = NSEdgeInsets()
        let inset = (height - rowHeight) / 2
        document.inset = inset
        document.rowHeight = rowHeight
        let documentHeight = inset * 2 + CGFloat(values.count) * rowHeight
        if document.frame.size != NSSize(width: width, height: documentHeight) {
            document.frame = NSRect(x: 0, y: 0, width: width, height: documentHeight)
        }

        if isUserScrolling || animatingTo != nil {
            return
        }
        setOffset(offset(for: selectedValue))
        hasAligned = true
    }

    override func scrollWheel(with event: NSEvent) {
        animatingTo = nil
        isUserScrolling = true
        super.scrollWheel(with: event)
        scheduleSnap()
    }

    @objc private func boundsChanged(_ notification: Notification) {
        guard isUserScrolling || animatingTo != nil else { return }
        let value = nearestValue()
        guard document.centeredValue != value else { return }
        document.centeredValue = value
        document.needsDisplay = true
        if isUserScrolling {
            selectedValue = value
            onSelect(value)
        }
    }

    @objc private func liveScrollEnded(_ notification: Notification) {
        guard isUserScrolling else { return }
        finishUserScroll()
    }

    private func scheduleSnap() {
        snapWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.finishUserScroll()
        }
        snapWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08, execute: work)
    }

    private func finishUserScroll() {
        guard isUserScrolling else { return }
        let value = nearestValue()
        let shouldAnimate = abs(contentView.bounds.origin.y - offset(for: value)) > 0.5
        isUserScrolling = false
        selectedValue = value
        if shouldAnimate {
            animatingTo = value
        }
        onSelect(value)
        scrollTo(value, animated: shouldAnimate)
    }

    private func nearestValue() -> Int {
        guard !values.isEmpty else { return selectedValue }
        let index = Int((contentView.bounds.origin.y / rowHeight).rounded())
        return values[min(max(index, 0), values.count - 1)]
    }

    private func offset(for value: Int) -> CGFloat {
        guard let index = values.firstIndex(of: value) else { return 0 }
        return CGFloat(index) * rowHeight
    }

    private func setOffset(_ y: CGFloat) {
        guard abs(contentView.bounds.origin.y - y) > 0.5 else { return }
        contentView.setBoundsOrigin(NSPoint(x: 0, y: y))
        reflectScrolledClipView(contentView)
    }
}

private final class ClearClipView: NSClipView {
    override var isOpaque: Bool { false }
}

private final class TimeColumnDocument: NSView {
    var values: [Int] = []
    var rowHeight: CGFloat = 34
    var inset: CGFloat = 0
    var centeredValue = 0

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { false }

    override func draw(_ dirtyRect: NSRect) {
        for (index, value) in values.enumerated() {
            let rect = NSRect(
                x: 0,
                y: inset + CGFloat(index) * rowHeight,
                width: bounds.width,
                height: rowHeight
            )
            guard dirtyRect.intersects(rect) else { continue }
            let isCentered = value == centeredValue
            let text = String(format: "%02d", value) as NSString
            let font = NSFont.monospacedDigitSystemFont(ofSize: 16, weight: isCentered ? .semibold : .regular)
            let attributes: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: isCentered ? NSColor.controlAccentColor : NSColor.secondaryLabelColor,
            ]
            let size = text.size(withAttributes: attributes)
            text.draw(
                at: NSPoint(
                    x: (rect.width - size.width) / 2,
                    y: rect.minY + (rect.height - size.height) / 2
                ),
                withAttributes: attributes
            )
        }
    }

    override func mouseDown(with event: NSEvent) {
        guard let scrollView = enclosingScrollView as? TimeColumnScrollView else { return }
        let point = convert(event.locationInWindow, from: nil)
        let index = Int((point.y - inset) / rowHeight)
        guard values.indices.contains(index) else { return }
        scrollView.selectFromClick(values[index])
    }
}
