import AppKit
import SwiftUI

@MainActor
final class SettingsWindowController: NSWindowController {
    private weak var appController: AppController?

    init(appController: AppController) {
        self.appController = appController

        let contentView = FilePortalSettingsView(appController: appController)
        let hostingController = NSHostingController(rootView: contentView)

        let window = NSWindow(contentViewController: hostingController)
        window.title = "File Portal Settings"
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.setContentSize(NSSize(width: 560, height: 420))
        window.isReleasedWhenClosed = false
        window.center()

        super.init(window: window)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func show() {
        guard let window else {
            return
        }

        if let appController {
            window.contentViewController = NSHostingController(rootView: FilePortalSettingsView(appController: appController))
        }

        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }
}
