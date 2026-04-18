import AppKit
import FilePortalKit
import os
import SwiftUI

@MainActor
final class AppController: ObservableObject {
    @Published private(set) var settings: AppSettings
    @Published private(set) var indexedFiles: [IndexedFile] = []
    @Published private(set) var folderStatuses: [UUID: FolderScanStatus] = [:]

    private let folderStore: FolderStore
    private let fileIndexService = FileIndexService()
    private let shortcutManager = ShortcutManager()
    private let logger = Logger(subsystem: "com.fileportal.app", category: "hud")

    private lazy var settingsWindowController = SettingsWindowController(appController: self)
    private lazy var hudPresenter = HUDPresenter(appController: self)

    init(folderStore: FolderStore = FolderStore()) {
        self.folderStore = folderStore
        self.settings = folderStore.settings

        shortcutManager.onShortcut = { [weak self] in
            Task { @MainActor in
                self?.toggleHUD()
            }
        }

        registerShortcut()

        Task {
            await refreshIndex()
        }
    }

    var folders: [ConfiguredFolder] {
        settings.folders.sorted(by: { $0.displayOrder < $1.displayOrder })
    }

    var shortcutDisplayName: String {
        settings.hotkey.displayName
    }

    var preferredHUDWidth: CGFloat? {
        settings.hudWidth.map { CGFloat($0) }
    }

    func toggleHUD() {
        if hudPresenter.isVisible {
            hudPresenter.hide()
            return
        }

        guard !folders.isEmpty else {
            showSettings()
            return
        }

        Task {
            await refreshIndex()
            hudPresenter.show(
                files: indexedFiles,
                shortcutDisplayName: shortcutDisplayName,
                diagnosticsSummary: hudDiagnosticsSummary()
            )
        }
    }

    func showSettings() {
        settingsWindowController.show()
    }

    func refreshIndexNow() {
        Task {
            await refreshIndex()
        }
    }

    func addFolder() {
        let panel = NSOpenPanel()
        panel.prompt = "폴더 추가"
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = false

        guard panel.runModal() == .OK, let url = panel.url else {
            return
        }

        folderStore.addFolder(url: url)
        syncSettings()
        refreshIndexNow()
    }

    func removeFolder(id: UUID) {
        guard let index = folders.firstIndex(where: { $0.id == id }) else {
            return
        }

        folderStore.removeFolders(atOffsets: IndexSet(integer: index))
        syncSettings()
        refreshIndexNow()
    }

    func moveFolderUp(id: UUID) {
        guard let index = folders.firstIndex(where: { $0.id == id }), index > 0 else {
            return
        }

        folderStore.moveFolders(fromOffsets: IndexSet(integer: index), toOffset: index - 1)
        syncSettings()
        refreshIndexNow()
    }

    func moveFolderDown(id: UUID) {
        guard let index = folders.firstIndex(where: { $0.id == id }), index < folders.count - 1 else {
            return
        }

        folderStore.moveFolders(fromOffsets: IndexSet(integer: index), toOffset: index + 2)
        syncSettings()
        refreshIndexNow()
    }

    func status(for folder: ConfiguredFolder) -> FolderScanStatus.State {
        folderStatuses[folder.id]?.state ?? .available
    }

    func updateHUDWidth(_ width: CGFloat) {
        folderStore.updateHUDWidth(Double(width))
        settings = folderStore.settings
    }

    func quit() {
        NSApp.terminate(nil)
    }

    private func registerShortcut() {
        shortcutManager.register(shortcut: settings.hotkey)
    }

    private func syncSettings() {
        settings = folderStore.settings
        registerShortcut()
    }

    private func refreshIndex() async {
        let currentFolders = folders
        let service = fileIndexService

        let snapshot = await Task.detached(priority: .userInitiated) {
            service.scanFolders(currentFolders, limit: nil)
        }.value

        indexedFiles = snapshot.files
        folderStatuses = Dictionary(uniqueKeysWithValues: snapshot.statuses.map { ($0.id, $0) })

        logger.info("HUD refresh: files=\(self.indexedFiles.count, privacy: .public) statuses=\(self.hudDiagnosticsSummary(), privacy: .public)")

        if hudPresenter.isVisible {
            hudPresenter.update(
                files: indexedFiles,
                shortcutDisplayName: shortcutDisplayName,
                diagnosticsSummary: hudDiagnosticsSummary()
            )
        }
    }

    private func hudDiagnosticsSummary() -> String {
        let summaries = folders.map { folder -> String in
            switch status(for: folder) {
            case .available:
                return "\(folder.url.lastPathComponent): 준비됨"
            case .unavailable(let message):
                return "\(folder.url.lastPathComponent): \(message)"
            }
        }

        return summaries.joined(separator: " | ")
    }
}
