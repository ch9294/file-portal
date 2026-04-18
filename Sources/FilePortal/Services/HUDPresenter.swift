import AppKit
import FilePortalKit
import FilePortalUI
import SwiftUI

@MainActor
final class HUDPresenter: NSObject, NSWindowDelegate {
    private weak var appController: AppController?
    private lazy var viewModel = HUDViewModel()
    private lazy var hostingController = HUDHostingViewController(
        viewModel: viewModel,
        onOpenSettings: { [weak self] in
            self?.hide()
            self?.appController?.showSettings()
        },
        onResizeDragChanged: { [weak self] widthDelta in
            self?.resizePanel(widthDelta: widthDelta)
        },
        onResizeDragEnded: { [weak self] in
            self?.finishPanelResize()
        }
    )
    private lazy var panel: HUDPanel = makePanel()
    private var resizeOriginFrame: CGRect?

    init(appController: AppController) {
        self.appController = appController
        super.init()
    }

    var isVisible: Bool {
        panel.isVisible
    }

    func show(files: [IndexedFile], shortcutDisplayName: String, diagnosticsSummary: String?) {
        update(files: files, shortcutDisplayName: shortcutDisplayName, diagnosticsSummary: diagnosticsSummary)

        NSApp.activate(ignoringOtherApps: true)
        panel.orderFrontRegardless()
        panel.makeKey()
    }

    func update(files: [IndexedFile], shortcutDisplayName: String, diagnosticsSummary: String?) {
        let mouseLocation = NSEvent.mouseLocation
        let screen = screen(containing: mouseLocation) ?? NSScreen.main
        let visibleFrame = screen?.visibleFrame ?? NSScreen.screens.first?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1200, height: 800)
        let size = panelSize(for: files, visibleFrame: visibleFrame)
        let origin = HUDPositioner.panelOrigin(pointer: mouseLocation, panelSize: size, visibleFrame: visibleFrame)

        viewModel.update(
            files: files,
            shortcutDisplayName: shortcutDisplayName,
            diagnosticsSummary: diagnosticsSummary,
            panelSize: size
        )

        panel.setFrame(CGRect(origin: origin, size: size), display: true)
        panel.contentView?.frame = CGRect(origin: .zero, size: size)
        panel.contentView?.layoutSubtreeIfNeeded()
    }

    func hide() {
        viewModel.clearInteractionState()
        panel.orderOut(nil)
    }

    func windowWillResize(_ sender: NSWindow, to frameSize: NSSize) -> NSSize {
        let visibleFrame = sender.screen?.visibleFrame ?? NSScreen.main?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1200, height: 800)
        let width = HUDPanelSizing.clampedWidth(preferredWidth: frameSize.width, visibleFrame: visibleFrame)
        let constrainedSize = NSSize(width: width, height: sender.frame.height)
        viewModel.panelSize = constrainedSize
        return constrainedSize
    }

    func windowDidEndLiveResize(_ notification: Notification) {
        let width = panel.frame.width
        appController?.updateHUDWidth(width)
        viewModel.panelSize = panel.frame.size
    }

    func resizePanel(widthDelta: CGFloat) {
        guard panel.isVisible else {
            return
        }

        if resizeOriginFrame == nil {
            resizeOriginFrame = panel.frame
        }

        let visibleFrame = panel.screen?.visibleFrame ?? NSScreen.main?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1200, height: 800)
        let originalFrame = resizeOriginFrame ?? panel.frame
        let resizedFrame = HUDPanelSizing.resizedFrame(
            originalFrame: originalFrame,
            widthDelta: widthDelta,
            visibleFrame: visibleFrame
        )

        panel.setFrame(resizedFrame, display: true)
        viewModel.panelSize = resizedFrame.size
    }

    func finishPanelResize() {
        resizeOriginFrame = nil
        let width = panel.frame.width
        appController?.updateHUDWidth(width)
        viewModel.panelSize = panel.frame.size
    }

    private func makePanel() -> HUDPanel {
        let panel = HUDPanel()
        panel.delegate = self
        panel.contentViewController = hostingController
        panel.onClose = { [weak self] in
            self?.hide()
        }
        return panel
    }

    private func screen(containing point: CGPoint) -> NSScreen? {
        NSScreen.screens.first(where: { NSMouseInRect(point, $0.frame, false) })
    }

    private func panelSize(for files: [IndexedFile], visibleFrame: CGRect) -> CGSize {
        let preferredWidth = appController?.preferredHUDWidth
        let width = HUDPanelSizing.clampedWidth(preferredWidth: preferredWidth, visibleFrame: visibleFrame)
        let height = HUDPanelSizing.panelHeight(forRowCount: files.count)
        return CGSize(width: width, height: height)
    }
}

private final class HUDPanel: NSPanel {
    var onClose: (() -> Void)?

    init() {
        super.init(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel, .resizable],
            backing: .buffered,
            defer: false
        )

        isFloatingPanel = true
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        backgroundColor = .clear
        hasShadow = true
        isOpaque = false
        hidesOnDeactivate = false
        contentView?.wantsLayer = true
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func cancelOperation(_ sender: Any?) {
        onClose?()
    }

    override func resignKey() {
        super.resignKey()
        DispatchQueue.main.async { [weak self] in
            self?.onClose?()
        }
    }
}
