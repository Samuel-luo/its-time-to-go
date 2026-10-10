import AppKit
import SwiftUI

@MainActor
final class FloatingPanel: NSPanel {
    private let interactionView: PanelInteractionView

    init(
        record: FloatingWidgetRecord,
        event: CountdownEvent?,
        onFrameCommit: @escaping (WidgetFrame) -> Void
    ) {
        let initialFrame = NSRect(
            x: record.frame.x,
            y: record.frame.y,
            width: record.frame.width,
            height: record.frame.height
        )
        interactionView = PanelInteractionView(
            rootView: AnyView(Self.content(for: event)),
            onFrameCommit: onFrameCommit
        )

        super.init(
            contentRect: initialFrame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        minSize = NSSize(width: 180, height: 110)
        maxSize = NSSize(width: 640, height: 380)
        contentView = interactionView
    }

    func update(event: CountdownEvent?) {
        interactionView.update(rootView: AnyView(Self.content(for: event)))
    }

    private static func content(for event: CountdownEvent?) -> some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            CountdownCardView(
                event: event,
                now: context.date,
                displaysResizeHandle: true
            )
        }
        .padding(8)
    }
}

@MainActor
private final class PanelInteractionView: NSView {
    private let hostingView: NSHostingView<AnyView>
    private let onFrameCommit: (WidgetFrame) -> Void
    private var initialWindowFrame = NSRect.zero
    private var initialMouseLocation = NSPoint.zero
    private var isResizing = false

    private let resizeHandleSize: CGFloat = 20

    init(
        rootView: AnyView,
        onFrameCommit: @escaping (WidgetFrame) -> Void
    ) {
        hostingView = NSHostingView(rootView: rootView)
        self.onFrameCommit = onFrameCommit
        super.init(frame: .zero)
        addSubview(hostingView)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layout() {
        super.layout()
        hostingView.frame = bounds
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        bounds.contains(point) ? self : nil
    }

    override func resetCursorRects() {
        super.resetCursorRects()
        let resizeRect = NSRect(
            x: bounds.maxX - resizeHandleSize,
            y: bounds.minY,
            width: resizeHandleSize,
            height: resizeHandleSize
        )
        addCursorRect(bounds, cursor: .openHand)
        addCursorRect(resizeRect, cursor: .crosshair)
    }

    override func mouseDown(with event: NSEvent) {
        guard let window else { return }
        initialWindowFrame = window.frame
        initialMouseLocation = NSEvent.mouseLocation

        let location = convert(event.locationInWindow, from: nil)
        isResizing = location.x >= bounds.maxX - resizeHandleSize
            && location.y <= bounds.minY + resizeHandleSize
    }

    override func mouseDragged(with event: NSEvent) {
        guard let window else { return }

        let currentMouseLocation = NSEvent.mouseLocation
        let deltaX = currentMouseLocation.x - initialMouseLocation.x
        let deltaY = currentMouseLocation.y - initialMouseLocation.y

        if isResizing {
            let width = min(
                max(initialWindowFrame.width + deltaX, window.minSize.width),
                window.maxSize.width
            )
            let height = min(
                max(initialWindowFrame.height - deltaY, window.minSize.height),
                window.maxSize.height
            )
            let frame = NSRect(
                x: initialWindowFrame.minX,
                y: initialWindowFrame.maxY - height,
                width: width,
                height: height
            )
            window.setFrame(frame, display: true)
        } else {
            window.setFrameOrigin(
                NSPoint(
                    x: initialWindowFrame.minX + deltaX,
                    y: initialWindowFrame.minY + deltaY
                )
            )
        }
    }

    override func mouseUp(with event: NSEvent) {
        guard let frame = window?.frame else { return }
        onFrameCommit(
            WidgetFrame(
                x: frame.minX,
                y: frame.minY,
                width: frame.width,
                height: frame.height
            )
        )
    }

    func update(rootView: AnyView) {
        hostingView.rootView = rootView
    }
}
