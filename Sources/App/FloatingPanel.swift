import AppKit
import SwiftUI

@MainActor
final class FloatingChromeModel: ObservableObject {
    @Published var showsResizeCapsule = false
}

private struct FloatingCountdownView: View {
    @ObservedObject var chrome: FloatingChromeModel
    let event: CountdownEvent?
    let style: FloatingWidgetStyle

    private var drawsPlate: Bool {
        guard style.chrome == .liquidGlass else { return true }
        if #available(macOS 26.0, *) {
            return false
        }
        return true
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            CountdownCardView(
                event: event,
                now: context.date,
                drawsChrome: drawsPlate,
                showsResizeCapsule: chrome.showsResizeCapsule,
                scalesTextWithWindow: true,
                style: style
            )
        }
    }
}

@MainActor
final class FloatingPanel: NSPanel {
    private let interactionView: PanelInteractionView

    init(
        record: FloatingWidgetRecord,
        event: CountdownEvent?,
        onFrameCommit: @escaping (WidgetFrame) -> Void,
        onSecondaryClick: @escaping (NSView, NSEvent) -> Void
    ) {
        let initialFrame = NSRect(
            x: record.frame.x,
            y: record.frame.y,
            width: record.frame.width,
            height: record.frame.height
        )
        let chrome = FloatingChromeModel()
        interactionView = PanelInteractionView(
            chrome: chrome,
            style: record.style,
            rootView: AnyView(
                FloatingCountdownView(chrome: chrome, event: event, style: record.style)
            ),
            onFrameCommit: onFrameCommit,
            onSecondaryClick: onSecondaryClick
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
        hasShadow = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        isMovableByWindowBackground = false
        acceptsMouseMovedEvents = true
        minSize = NSSize(
            width: WidgetFrame.minimumSize.width,
            height: WidgetFrame.minimumSize.height
        )
        maxSize = NSSize(width: 640, height: 380)
        contentView = interactionView
    }

    /// Inactive panels draw Liquid Glass as a flat blur. The Dock stays clear because
    /// system windows report an active appearance without becoming key.
    @objc func _hasActiveAppearanceIgnoringKeyFocus() -> Bool { true }

    func update(event: CountdownEvent?, style: FloatingWidgetStyle) {
        interactionView.update(
            rootView: AnyView(
                FloatingCountdownView(
                    chrome: interactionView.chrome,
                    event: event,
                    style: style
                )
            ),
            style: style
        )
    }
}

@MainActor
final class PanelInteractionView: NSView {
    let chrome: FloatingChromeModel
    private let hostingView: ClearHostingView
    private let onFrameCommit: (WidgetFrame) -> Void
    private let onSecondaryClick: (NSView, NSEvent) -> Void
    private var trackingArea: NSTrackingArea?
    private var initialWindowFrame = NSRect.zero
    private var initialMouseLocation = NSPoint.zero
    private var isResizing = false
    private var isDragging = false

    override var isOpaque: Bool { false }

    private let resizeHandleSize: CGFloat = 36
    private var style: FloatingWidgetStyle
    private var glassView: NSView?
    private var tintView: NSView?

    init(
        chrome: FloatingChromeModel,
        style: FloatingWidgetStyle,
        rootView: AnyView,
        onFrameCommit: @escaping (WidgetFrame) -> Void,
        onSecondaryClick: @escaping (NSView, NSEvent) -> Void
    ) {
        self.chrome = chrome
        self.style = style
        hostingView = ClearHostingView(rootView: rootView)
        self.onFrameCommit = onFrameCommit
        self.onSecondaryClick = onSecondaryClick
        super.init(frame: .zero)
        addSubview(hostingView)
        updateGlass()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layout() {
        super.layout()
        glassView?.frame = bounds
        tintView?.frame = bounds
        hostingView.frame = bounds
        window?.invalidateCursorRects(for: self)
    }

    override func resetCursorRects() {
        super.resetCursorRects()
        addCursorRect(bounds, cursor: .openHand)
        addCursorRect(resizeRegion, cursor: resizeCursor)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingArea {
            removeTrackingArea(trackingArea)
        }
        let area = NSTrackingArea(
            rect: .zero,
            options: [
                .mouseMoved,
                .mouseEnteredAndExited,
                .activeAlways,
                .enabledDuringMouseDrag,
                .inVisibleRect,
            ],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        trackingArea = area
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        cardRect.contains(point) ? self : nil
    }

    /// Deliver the first click even when this panel's app is not active.
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }

    override func mouseEntered(with event: NSEvent) {
        updatePointer(with: event)
    }

    override func mouseMoved(with event: NSEvent) {
        updatePointer(with: event)
    }

    override func mouseExited(with event: NSEvent) {
        guard !isResizing else { return }
        chrome.showsResizeCapsule = false
        NSCursor.arrow.set()
    }

    override func mouseDown(with event: NSEvent) {
        guard let window else { return }
        initialWindowFrame = window.frame
        initialMouseLocation = NSEvent.mouseLocation

        let location = convert(event.locationInWindow, from: nil)
        isResizing = resizeRegion.contains(location)
        isDragging = !isResizing
        if isResizing {
            chrome.showsResizeCapsule = true
        }
        installCursor(at: location)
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
        installCursor(at: convert(event.locationInWindow, from: nil))
    }

    override func mouseUp(with event: NSEvent) {
        isDragging = false
        isResizing = false
        updatePointer(with: event)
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

    override func rightMouseDown(with event: NSEvent) {
        onSecondaryClick(self, event)
    }

    func update(rootView: AnyView, style: FloatingWidgetStyle) {
        self.style = style
        hostingView.rootView = rootView
        updateGlass()
    }

    private func updateGlass() {
        guard style.chrome == .liquidGlass, #available(macOS 26.0, *) else {
            detachGlass()
            return
        }

        let glass = (glassView as? LiquidGlassPlateView) ?? LiquidGlassPlateView(frame: bounds)
        glass.style = .clear
        glass.cornerRadius = 22
        glass.tintColor = nil
        if glass.contentView === hostingView {
            glass.contentView = nil
        }
        hostingView.translatesAutoresizingMaskIntoConstraints = true
        if hostingView.superview !== self {
            addSubview(hostingView)
        }
        if glass.superview !== self {
            glass.autoresizingMask = [.width, .height]
            addSubview(glass, positioned: .below, relativeTo: hostingView)
        }
        glass.frame = bounds
        hostingView.frame = bounds
        glassView = glass
        updateTint()
    }

    private func updateTint() {
        guard style.colorOpacity > 0.001 else {
            tintView?.removeFromSuperview()
            tintView = nil
            return
        }

        let tint = tintView ?? NSView(frame: bounds)
        tint.wantsLayer = true
        tint.layer?.isOpaque = false
        tint.layer?.cornerRadius = 22
        tint.layer?.masksToBounds = true
        tint.layer?.backgroundColor = NSColor(
            srgbRed: style.backgroundColor.red,
            green: style.backgroundColor.green,
            blue: style.backgroundColor.blue,
            alpha: style.colorOpacity
        ).cgColor
        if tint.superview !== self {
            addSubview(tint, positioned: .below, relativeTo: hostingView)
        }
        tint.frame = bounds
        tintView = tint
    }

    private func detachGlass() {
        if #available(macOS 26.0, *), let glass = glassView as? NSGlassEffectView {
            glass.contentView = nil
        }
        glassView?.removeFromSuperview()
        glassView = nil
        tintView?.removeFromSuperview()
        tintView = nil
        hostingView.translatesAutoresizingMaskIntoConstraints = true
        if hostingView.superview !== self {
            addSubview(hostingView)
        }
    }

    private var cardRect: NSRect {
        bounds
    }

    private var resizeRegion: NSRect {
        let card = cardRect
        return NSRect(
            x: card.maxX - resizeHandleSize,
            y: card.minY,
            width: resizeHandleSize,
            height: resizeHandleSize
        )
    }

    private func updatePointer(with event: NSEvent) {
        let location = convert(event.locationInWindow, from: nil)
        let showsCapsule = isResizing || resizeRegion.contains(location)
        if chrome.showsResizeCapsule != showsCapsule {
            chrome.showsResizeCapsule = showsCapsule
            window?.invalidateCursorRects(for: self)
        }
        installCursor(at: location)
    }

    private func installCursor(at location: NSPoint) {
        cursor(at: location).set()
        DispatchQueue.main.async { [weak self] in
            guard let self, let window = self.window else { return }
            let currentLocation = self.convert(
                window.mouseLocationOutsideOfEventStream,
                from: nil
            )
            guard self.bounds.contains(currentLocation) else { return }
            self.cursor(at: currentLocation).set()
        }
    }

    private func cursor(at location: NSPoint) -> NSCursor {
        if isResizing || resizeRegion.contains(location) {
            return resizeCursor
        }
        return isDragging ? .closedHand : .openHand
    }

    private var resizeCursor: NSCursor {
        if #available(macOS 15.0, *) {
            NSCursor.frameResize(position: .bottomRight, directions: .all)
        } else {
            .crosshair
        }
    }
}

@available(macOS 26.0, *)
private final class LiquidGlassPlateView: NSGlassEffectView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        style = .clear
        cornerRadius = 22
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isOpaque: Bool { false }
}

private final class ClearHostingView: NSHostingView<AnyView> {
    override var isOpaque: Bool { false }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        layer?.isOpaque = false
        layer?.backgroundColor = NSColor.clear.cgColor
    }
}
