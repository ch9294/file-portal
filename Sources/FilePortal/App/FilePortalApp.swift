import SwiftUI

@main
struct FilePortalApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var appController = AppController()

    var body: some Scene {
        MenuBarExtra("파일 포털", systemImage: "paperclip.circle.fill") {
            Button("HUD 열기") {
                appController.toggleHUD()
            }

            Button("파일 목록 새로고침") {
                appController.refreshIndexNow()
            }

            Divider()

            Button("설정…") {
                appController.showSettings()
            }

            Divider()

            Button("종료") {
                appController.quit()
            }
        }
        .menuBarExtraStyle(.menu)
    }
}
