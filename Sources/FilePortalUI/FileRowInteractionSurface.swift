import AppKit
import SwiftUI

struct FileRowInteractionSurface: NSViewRepresentable {
    let onHoverChanged: (Bool) -> Void
    let onClick: (Bool) -> Void
    let dragPayloadProvider: () -> [URL]

    func makeNSView(context: Context) -> InteractionView {
        let view = InteractionView()
        view.onHoverChanged = onHoverChanged
        view.onClick = onClick
        view.dragPayloadProvider = dragPayloadProvider
        return view
    }

    func updateNSView(_ nsView: InteractionView, context: Context) {
        nsView.onHoverChanged = onHoverChanged
        nsView.onClick = onClick
        nsView.dragPayloadProvider = dragPayloadProvider
    }
}

final class InteractionView: NSView, NSDraggingSource {
    var onHoverChanged: ((Bool) -> Void)?
    var onClick: ((Bool) -> Void)?
    var dragPayloadProvider: (() -> [URL])?

    private var trackingAreaReference: NSTrackingArea?
    private var mouseDownLocation: NSPoint?
    private var dragHasStarted = false

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var acceptsFirstResponder: Bool { true }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()

        if let trackingAreaReference {
            removeTrackingArea(trackingAreaReference)
        }

        let trackingAreaReference = NSTrackingArea(
            rect: bounds,
            options: [.activeAlways, .inVisibleRect, .mouseEnteredAndExited],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(trackingAreaReference)
        self.trackingAreaReference = trackingAreaReference
    }

    override func mouseEntered(with event: NSEvent) {
        onHoverChanged?(true)
    }

    override func mouseExited(with event: NSEvent) {
        onHoverChanged?(false)
    }

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        mouseDownLocation = convert(event.locationInWindow, from: nil)
        dragHasStarted = false
        onClick?(event.modifierFlags.contains(.command))
    }

    override func mouseDragged(with event: NSEvent) {
        guard !dragHasStarted, let mouseDownLocation else {
            return
        }

        let location = convert(event.locationInWindow, from: nil)
        let deltaX = location.x - mouseDownLocation.x
        let deltaY = location.y - mouseDownLocation.y
        let distance = hypot(deltaX, deltaY)

        guard distance >= 4, let fileURLs = dragPayloadProvider?(), !fileURLs.isEmpty else {
            return
        }

        dragHasStarted = true
        beginDraggingSession(with: makeDraggingItems(for: fileURLs), event: event, source: self)
    }

    override func mouseUp(with event: NSEvent) {
        mouseDownLocation = nil
        dragHasStarted = false
    }

    override func scrollWheel(with event: NSEvent) {
        nextResponder?.scrollWheel(with: event)
    }

    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        .copy
    }

    func ignoreModifierKeys(for session: NSDraggingSession) -> Bool {
        false
    }

    private func makeDraggingItems(for fileURLs: [URL]) -> [NSDraggingItem] {
        fileURLs.enumerated().map { index, fileURL in
            let draggingItem = NSDraggingItem(pasteboardWriter: fileURL as NSURL)
            let icon = NSWorkspace.shared.icon(forFile: fileURL.path)
            icon.size = NSSize(width: 44, height: 44)

            let origin = NSPoint(x: 8 + CGFloat(index * 10), y: 8 - CGFloat(index * 4))
            draggingItem.setDraggingFrame(
                NSRect(origin: origin, size: NSSize(width: 44, height: 44)),
                contents: icon
            )
            return draggingItem
        }
    }
}
