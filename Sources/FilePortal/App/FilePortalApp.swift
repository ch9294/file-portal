import SwiftUI

@main
struct FilePortalApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var appController = AppController()

    var body: some Scene {
        MenuBarExtra("File Portal", systemImage: "paperclip.circle.fill") {
            Button("Show HUD") {
                appController.toggleHUD()
            }

            Button("Refresh Index") {
                appController.refreshIndexNow()
            }

            Divider()

            Button("Settings…") {
                appController.showSettings()
            }

            Divider()

            Button("Quit") {
                appController.quit()
            }
        }
        .menuBarExtraStyle(.menu)
    }
}
