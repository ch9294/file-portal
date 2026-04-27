import AppKit
import AVFoundation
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
        onPreviewHover: { [weak self] file, rowScreenFrame in
            self?.handlePreviewHover(file: file, rowScreenFrame: rowScreenFrame)
        }
    )
    private lazy var panel: HUDPanel = makePanel()
    private lazy var previewPanel = HUDPreviewPanel()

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
        let size = panelSize(for: files)
        let origin = HUDPositioner.panelOrigin(pointer: mouseLocation, panelSize: size, visibleFrame: visibleFrame)

        viewModel.update(
            files: files,
            shortcutDisplayName: shortcutDisplayName,
            diagnosticsSummary: diagnosticsSummary,
            panelSize: size
        )
        previewPanel.hide()

        panel.setFrame(CGRect(origin: origin, size: size), display: true)
        panel.contentView?.frame = CGRect(origin: .zero, size: size)
        panel.contentView?.layoutSubtreeIfNeeded()
    }

    func hide() {
        viewModel.clearInteractionState()
        previewPanel.hide()
        panel.orderOut(nil)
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

    private func panelSize(for files: [IndexedFile]) -> CGSize {
        let height = HUDPanelSizing.panelHeight(forRowCount: files.count)
        return CGSize(width: 430, height: height)
    }

    private func handlePreviewHover(file: IndexedFile?, rowScreenFrame: CGRect?) {
        guard panel.isVisible, let file, let rowScreenFrame else {
            previewPanel.hide()
            return
        }

        let popupSize = previewSize(for: file)
        let screen = screen(containing: CGPoint(x: rowScreenFrame.midX, y: rowScreenFrame.midY)) ?? panel.screen ?? NSScreen.main
        let visibleFrame = screen?.visibleFrame ?? NSScreen.screens.first?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1200, height: 800)
        let origin = HUDPreviewPopupLayout.panelOrigin(
            rowScreenFrame: rowScreenFrame,
            popupSize: popupSize,
            visibleFrame: visibleFrame
        )

        previewPanel.show(file: file, frame: CGRect(origin: origin, size: popupSize))
    }

    private func previewSize(for file: IndexedFile) -> CGSize {
        switch file.category {
        case .image:
            if let image = NSImage(contentsOf: file.fileURL), image.size.width > 0, image.size.height > 0 {
                return HUDPreviewPopupLayout.mediaPanelSize(mediaSize: image.size)
            }
            return HUDPreviewPopupLayout.defaultFallbackSize
        case .video:
            if let videoSize = videoNaturalSize(for: file.fileURL) {
                return HUDPreviewPopupLayout.mediaPanelSize(mediaSize: videoSize)
            }
            return HUDPreviewPopupLayout.defaultMediaMaxSize
        case .pdf:
            return HUDPreviewPopupLayout.defaultDocumentSize
        case .text, .other:
            return HUDPreviewPopupLayout.defaultFallbackSize
        }
    }

    private func videoNaturalSize(for fileURL: URL) -> CGSize? {
        let asset = AVURLAsset(url: fileURL)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true

        guard let image = try? generator.copyCGImage(at: .zero, actualTime: nil) else {
            return nil
        }

        return CGSize(width: image.width, height: image.height)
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

private final class HUDPreviewPanel: NSPanel {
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

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func show(file: IndexedFile, frame: CGRect) {
        contentViewController = NSHostingController(
            rootView: PreviewPopupContentView(file: file)
                .frame(width: frame.width, height: frame.height)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        )
        setFrame(frame, display: true)
        orderFrontRegardless()
    }

    func hide() {
        orderOut(nil)
        contentViewController = nil
    }
}
