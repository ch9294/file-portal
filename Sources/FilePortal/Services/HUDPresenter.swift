import AppKit
import FilePortalKit
import FilePortalUI
import SwiftUI

@MainActor
final class HUDPresenter {
    private weak var appController: AppController?
    private lazy var viewModel = HUDViewModel()
    private lazy var hostingController = HUDHostingViewController(
        viewModel: viewModel,
        onOpenSettings: { [weak self] in
            self?.hide()
            self?.appController?.showSettings()
        }
    )
    private lazy var panel: HUDPanel = makePanel()

    init(appController: AppController) {
        self.appController = appController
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
        let size = panelSize(for: files)
        let mouseLocation = NSEvent.mouseLocation
        let screen = screen(containing: mouseLocation) ?? NSScreen.main
        let visibleFrame = screen?.visibleFrame ?? NSScreen.screens.first?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1200, height: 800)
        let origin = HUDPositioner.panelOrigin(pointer: mouseLocation, panelSize: size, visibleFrame: visibleFrame)

        viewModel.update(
            files: files,
            shortcutDisplayName: shortcutDisplayName,
            diagnosticsSummary: diagnosticsSummary,
            panelSize: size
        )
        hostingController.updateRootView()

        panel.setFrame(CGRect(origin: origin, size: size), display: true)
        panel.contentView?.frame = CGRect(origin: .zero, size: size)
        panel.contentView?.layoutSubtreeIfNeeded()
    }

    func hide() {
        panel.orderOut(nil)
    }

    private func makePanel() -> HUDPanel {
        let panel = HUDPanel()
        panel.contentViewController = hostingController
        panel.onClose = { [weak self] in
            self?.hide()
        }
        return panel
    }

    private func screen(containing point: CGPoint) -> NSScreen? {
        NSScreen.screens.first(where: { NSMouseInRect(point, $0.frame, false) })
    }

    private func panelSize(for files: [IndexedFile]) -> CGSize {
        let rowCount = max(files.count, 1)
        let height = min(max(CGFloat(rowCount) * 54 + 74, 170), 420)
        return CGSize(width: 360, height: height)
    }
}

private final class HUDPanel: NSPanel {
    var onClose: (() -> Void)?

    init() {
        super.init(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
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
