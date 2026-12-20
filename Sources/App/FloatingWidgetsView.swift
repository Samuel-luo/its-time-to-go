import SwiftUI

struct FloatingWidgetsView: View {
    @ObservedObject var store: EventStore
    let manager: FloatingPanelManager

    @State private var isAddingWidget = false
    @State private var editingWidgetID: UUID?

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
                    Section {
                        ForEach(store.snapshot.floatingWidgets) { record in
                            FloatingWidgetRow(record: record, store: store) {
                                editingWidgetID = record.id
                            }
                        }
                    } footer: {
                        Text("非循环事件右键删除悬浮组件；循环事件本轮结束后右键进入下一轮；事件已删除或不可用时也可右键移除。")
                    }
                }
            }
        }
        .modifier(HiddenTopScrollEdge())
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
        .sheet(isPresented: editingStylePresented) {
            if let editingWidgetID, let record = widget(id: editingWidgetID) {
                FloatingWidgetStyleEditor(
                    style: record.style,
                    event: store.event(id: record.eventID)
                ) { style in
                    store.updateFloatingWidgetStyle(id: record.id, style: style)
                }
                .id(record.id)
            }
        }
    }

    private var editingStylePresented: Binding<Bool> {
        Binding(
            get: { editingWidgetID != nil },
            set: { if !$0 { editingWidgetID = nil } }
        )
    }

    private func widget(id: UUID) -> FloatingWidgetRecord? {
        store.snapshot.floatingWidgets.first { $0.id == id }
    }
}

private struct FloatingWidgetRow: View {
    let record: FloatingWidgetRecord
    @ObservedObject var store: EventStore
    let onEditStyle: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "rectangle.on.rectangle")
                .font(.title2)
                .foregroundStyle(.tint)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 3) {
                Text(event?.isDeleted == true ? "事件已删除" : event?.name ?? "事件不可用")
                    .font(.headline)
                Text(statusText)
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
                // Keep the current binding visible even after it completes, but
                // never offer completed events for a new binding.
                if let event, !store.activeEvents.contains(where: { $0.id == event.id }) {
                    Text(event.isDeleted ? "事件已删除" : "\(event.name)（已完成）")
                        .tag(event.id)
                }
                if event == nil {
                    Text("事件不可用").tag(record.eventID)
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

            EditIconButton(action: onEditStyle)
                .frame(width: 28, height: 28)
                .help("编辑样式")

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

    private var statusText: String {
        let visibility = record.isVisible ? "正在显示" : "已隐藏"
        return "\(visibility) · \(record.style.chrome.title)"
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

struct FloatingWidgetStyleEditor: View {
    @Environment(\.dismiss) private var dismiss

    let event: CountdownEvent?
    let apply: (FloatingWidgetStyle) -> Void

    @State private var draft: FloatingWidgetStyle

    init(
        style: FloatingWidgetStyle,
        event: CountdownEvent?,
        apply: @escaping (FloatingWidgetStyle) -> Void
    ) {
        self.event = event
        self.apply = apply
        _draft = State(initialValue: style)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("小组件样式")
                .font(.title2.bold())

            TimelineView(.periodic(from: .now, by: 1)) { context in
                CountdownCardView(event: event, now: context.date, style: draft)
                    .frame(width: 280, height: 150)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color.blue.opacity(0.28),
                                        Color.orange.opacity(0.22),
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    }
            }

            Form {
                Picker("样式", selection: $draft.chrome) {
                    ForEach(FloatingChromeKind.allCases) { kind in
                        Text(kind.title).tag(kind)
                    }
                }
                .pickerStyle(.segmented)

                Text(draft.chrome.detail)
                    .font(.callout)
                    .foregroundStyle(.secondary)

                LabeledContent("背景颜色") {
                    ColorChoiceControl(color: $draft.backgroundColor, amount: $draft.colorOpacity)
                }

                if draft.chrome == .blur {
                    LabeledContent("模糊半径") {
                        HStack(spacing: 8) {
                            Slider(value: $draft.blurRadius, in: 0 ... 40, step: 1)
                            Text("\(Int(draft.blurRadius.rounded()))")
                                .monospacedDigit()
                                .frame(width: 28, alignment: .trailing)
                        }
                    }
                }

                Toggle(
                    "自定义文字颜色",
                    isOn: Binding(
                        get: { draft.textColor != nil },
                        set: { isOn in
                            draft.textColor = isOn
                                ? (draft.textColor ?? WidgetColor(red: 1, green: 1, blue: 1))
                                : nil
                        }
                    )
                )

                if draft.textColor != nil {
                    LabeledContent("文字颜色") {
                        ColorChoiceControl(
                            color: Binding(
                                get: { draft.textColor ?? WidgetColor(red: 1, green: 1, blue: 1) },
                                set: { newColor in
                                    var updated = newColor
                                    updated.opacity = draft.textColor?.opacity ?? updated.opacity
                                    draft.textColor = updated
                                }
                            ),
                            amount: Binding(
                                get: { draft.textColor?.opacity ?? 1 },
                                set: { draft.textColor?.opacity = $0 }
                            )
                        )
                    }
                }
            }
            .formStyle(.grouped)

            HStack {
                Spacer()
                Button("取消") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button("确定") {
                    apply(draft)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 480)
        .onChange(of: draft.chrome) { _, chrome in
            prepareDefaults(for: chrome)
        }
    }

    private func prepareDefaults(for chrome: FloatingChromeKind) {
        switch chrome {
        case .blur:
            if draft.blurRadius < 1 {
                draft.blurRadius = 18
            }
            if draft.colorOpacity < 0.08 {
                draft.colorOpacity = 0.22
            }
        case .solid where draft.colorOpacity < 0.5:
            draft.colorOpacity = 0.92
        default:
            break
        }
    }
}

private struct ColorChoiceControl: View {
    @Binding var color: WidgetColor
    @Binding var amount: Double

    @State private var rememberedAmount: Double
    @State private var showsPicker = false

    init(color: Binding<WidgetColor>, amount: Binding<Double>) {
        _color = color
        _amount = amount
        let current = amount.wrappedValue
        _rememberedAmount = State(initialValue: current > 0.001 ? current : 1)
    }

    private var isColored: Bool {
        amount > 0.001
    }

    var body: some View {
        HStack(spacing: 8) {
            Button {
                if isColored {
                    showsPicker = true
                } else {
                    amount = rememberedAmount > 0.001 ? rememberedAmount : 1
                }
            } label: {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color(.sRGB, red: color.red, green: color.green, blue: color.blue))
                    .frame(width: 28, height: 16)
                    .overlay {
                        RoundedRectangle(cornerRadius: 4)
                            .strokeBorder(
                                isColored ? Color.accentColor : Color.secondary.opacity(0.55),
                                lineWidth: isColored ? 2 : 1
                            )
                    }
            }
            .buttonStyle(.plain)
            .help(isColored ? "选择颜色" : "使用颜色")
            .accessibilityLabel(isColored ? "选择颜色" : "使用颜色")
            .popover(isPresented: $showsPicker, arrowEdge: .bottom) {
                SimpleColorPicker(initial: color, opacity: amount) { picked in
                    amount = picked.opacity
                    var updated = color
                    updated.red = picked.red
                    updated.green = picked.green
                    updated.blue = picked.blue
                    color = updated
                    showsPicker = false
                }
            }

            Button {
                if isColored {
                    rememberedAmount = amount
                }
                amount = 0
            } label: {
                TransparentSwatch(isSelected: !isColored)
            }
            .buttonStyle(.plain)
            .help("透明")
            .accessibilityLabel("透明")
        }
        .onChange(of: amount) { _, newValue in
            if newValue > 0.001 {
                rememberedAmount = newValue
            }
        }
    }
}

private struct SimpleColorPicker: View {
    @State private var hue: Double
    @State private var saturation: Double
    @State private var brightness: Double
    @State private var redText: String
    @State private var greenText: String
    @State private var blueText: String
    @State private var opacity: Double

    let onConfirm: (WidgetColor) -> Void

    init(initial: WidgetColor, opacity: Double, onConfirm: @escaping (WidgetColor) -> Void) {
        let hsv = Self.hsv(from: initial)
        _hue = State(initialValue: hsv.hue)
        _saturation = State(initialValue: hsv.saturation)
        _brightness = State(initialValue: hsv.brightness)
        let channels = Self.channels(of: initial)
        _redText = State(initialValue: String(channels.red))
        _greenText = State(initialValue: String(channels.green))
        _blueText = State(initialValue: String(channels.blue))
        _opacity = State(initialValue: min(max(opacity, 0), 1))
        self.onConfirm = onConfirm
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ColorGamut(
                hue: hue,
                saturation: saturation,
                brightness: brightness
            ) { saturation, brightness in
                self.saturation = saturation
                self.brightness = brightness
            }
            .frame(height: 150)

            HueStrip(hue: hue) { hue in
                self.hue = hue
            }
            .frame(height: 14)

            HStack(spacing: 8) {
                channelField("R", text: $redText)
                channelField("G", text: $greenText)
                channelField("B", text: $blueText)
            }

            HStack(spacing: 8) {
                Text("透明度")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Slider(value: $opacity, in: 0 ... 1)
                Text("\(Int((opacity * 100).rounded()))")
                    .font(.caption.monospacedDigit())
                    .frame(width: 28, alignment: .trailing)
            }

            HStack {
                Spacer()
                Button("确定") {
                    let rgb = Self.rgb(hue: hue, saturation: saturation, brightness: brightness)
                    onConfirm(
                        WidgetColor(
                            red: rgb.red,
                            green: rgb.green,
                            blue: rgb.blue,
                            opacity: opacity
                        )
                    )
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
        }
        .padding(16)
        .frame(width: 280)
        .onChange(of: hue) { _, _ in
            syncTextFromGamut()
        }
        .onChange(of: saturation) { _, _ in
            syncTextFromGamut()
        }
        .onChange(of: brightness) { _, _ in
            syncTextFromGamut()
        }
        .onChange(of: redText) { _, _ in
            syncGamutFromText()
        }
        .onChange(of: greenText) { _, _ in
            syncGamutFromText()
        }
        .onChange(of: blueText) { _, _ in
            syncGamutFromText()
        }
    }

    private func channelField(_ title: String, text: Binding<String>) -> some View {
        HStack(spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            TextField(title, text: text)
                .textFieldStyle(.roundedBorder)
                .font(.body.monospacedDigit())
        }
    }

    private func syncTextFromGamut() {
        let rgb = Self.rgb(hue: hue, saturation: saturation, brightness: brightness)
        let next = Self.channels(
            red: rgb.red,
            green: rgb.green,
            blue: rgb.blue
        )
        let red = String(next.red)
        let green = String(next.green)
        let blue = String(next.blue)
        if redText != red { redText = red }
        if greenText != green { greenText = green }
        if blueText != blue { blueText = blue }
    }

    private func syncGamutFromText() {
        guard
            let red = Self.channel(redText),
            let green = Self.channel(greenText),
            let blue = Self.channel(blueText)
        else {
            return
        }
        let current = Self.rgb(hue: hue, saturation: saturation, brightness: brightness)
        let shown = Self.channels(red: current.red, green: current.green, blue: current.blue)
        guard red != shown.red || green != shown.green || blue != shown.blue else { return }
        let hsv = Self.hsv(
            from: WidgetColor(
                red: Double(red) / 255,
                green: Double(green) / 255,
                blue: Double(blue) / 255
            )
        )
        hue = hsv.hue
        saturation = hsv.saturation
        brightness = hsv.brightness
    }

    private static func channel(_ text: String) -> Int? {
        guard let value = Int(text), (0 ... 255).contains(value) else { return nil }
        return value
    }

    private static func channels(of color: WidgetColor) -> (red: Int, green: Int, blue: Int) {
        channels(red: color.red, green: color.green, blue: color.blue)
    }

    private static func channels(
        red: Double,
        green: Double,
        blue: Double
    ) -> (red: Int, green: Int, blue: Int) {
        (
            Int((red * 255).rounded()),
            Int((green * 255).rounded()),
            Int((blue * 255).rounded())
        )
    }

    private static func hsv(from color: WidgetColor) -> (hue: Double, saturation: Double, brightness: Double) {
        let red = color.red
        let green = color.green
        let blue = color.blue
        let maxValue = max(red, green, blue)
        let minValue = min(red, green, blue)
        let delta = maxValue - minValue
        let saturation = maxValue == 0 ? 0 : delta / maxValue
        var hue = 0.0
        if delta > 0 {
            if maxValue == red {
                hue = (green - blue) / delta
                if hue < 0 { hue += 6 }
            } else if maxValue == green {
                hue = (blue - red) / delta + 2
            } else {
                hue = (red - green) / delta + 4
            }
            hue /= 6
        }
        return (hue, saturation, maxValue)
    }

    private static func rgb(
        hue: Double,
        saturation: Double,
        brightness: Double
    ) -> (red: Double, green: Double, blue: Double) {
        let scaledHue = hue * 6
        let sector = Int(scaledHue.rounded(.down)) % 6
        let fraction = scaledHue - Double(Int(scaledHue.rounded(.down)))
        let p = brightness * (1 - saturation)
        let q = brightness * (1 - fraction * saturation)
        let t = brightness * (1 - (1 - fraction) * saturation)
        switch sector {
        case 0:
            return (brightness, t, p)
        case 1:
            return (q, brightness, p)
        case 2:
            return (p, brightness, t)
        case 3:
            return (p, q, brightness)
        case 4:
            return (t, p, brightness)
        default:
            return (brightness, p, q)
        }
    }
}

private struct ColorGamut: View {
    var hue: Double
    var saturation: Double
    var brightness: Double
    var onChange: (Double, Double) -> Void

    var body: some View {
        GeometryReader { proxy in
            let width = max(proxy.size.width, 1)
            let height = max(proxy.size.height, 1)
            ZStack {
                LinearGradient(
                    colors: [.white, Color(hue: hue, saturation: 1, brightness: 1)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                LinearGradient(
                    colors: [.clear, .black],
                    startPoint: .top,
                    endPoint: .bottom
                )
                Circle()
                    .strokeBorder(.white, lineWidth: 2)
                    .background { Circle().strokeBorder(.black.opacity(0.45), lineWidth: 1) }
                    .frame(width: 14, height: 14)
                    .position(
                        x: min(max(saturation, 0), 1) * width,
                        y: (1 - min(max(brightness, 0), 1)) * height
                    )
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let x = min(max(value.location.x / width, 0), 1)
                        let y = min(max(value.location.y / height, 0), 1)
                        onChange(x, 1 - y)
                    }
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct HueStrip: View {
    var hue: Double
    var onChange: (Double) -> Void

    private var spectrum: [Color] {
        stride(from: 0.0, through: 1.0, by: 1.0 / 12).map { value in
            Color(hue: value, saturation: 1, brightness: 1)
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let width = max(proxy.size.width, 1)
            ZStack(alignment: .leading) {
                LinearGradient(colors: spectrum, startPoint: .leading, endPoint: .trailing)
                RoundedRectangle(cornerRadius: 2)
                    .strokeBorder(.white, lineWidth: 2)
                    .background {
                        RoundedRectangle(cornerRadius: 2)
                            .strokeBorder(.black.opacity(0.45), lineWidth: 1)
                    }
                    .frame(width: 6, height: proxy.size.height + 4)
                    .offset(x: min(max(hue, 0), 1) * width - 3)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        onChange(min(max(value.location.x / width, 0), 1))
                    }
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
    }
}

private struct TransparentSwatch: View {
    var isSelected: Bool

    var body: some View {
        Canvas { context, size in
            let cell: CGFloat = 4
            let columns = Int(ceil(size.width / cell))
            let rows = Int(ceil(size.height / cell))
            for row in 0 ..< rows {
                for column in 0 ..< columns where (row + column).isMultiple(of: 2) {
                    let rect = CGRect(
                        x: CGFloat(column) * cell,
                        y: CGFloat(row) * cell,
                        width: cell,
                        height: cell
                    )
                    context.fill(Path(rect), with: .color(.secondary.opacity(0.38)))
                }
            }
        }
        .frame(width: 28, height: 16)
        .clipShape(RoundedRectangle(cornerRadius: 4))
        .overlay {
            RoundedRectangle(cornerRadius: 4)
                .strokeBorder(
                    isSelected ? Color.accentColor : Color.secondary.opacity(0.55),
                    lineWidth: isSelected ? 2 : 1
                )
        }
    }
}
