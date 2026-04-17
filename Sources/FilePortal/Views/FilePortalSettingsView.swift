import FilePortalKit
import SwiftUI

struct FilePortalSettingsView: View {
    @ObservedObject var appController: AppController

    @State private var selectedFolderID: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Folder Sources")
                    .font(.title2.weight(.semibold))

                Text("Files from these folders appear in the HUD. Current shortcut: \(appController.shortcutDisplayName)")
                    .foregroundStyle(.secondary)
            }

            if appController.folders.isEmpty {
                ContentUnavailableView(
                    "No folders added",
                    systemImage: "folder.badge.plus",
                    description: Text("Add one or more folders that usually contain the files you drag into browsers.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(selection: $selectedFolderID) {
                    ForEach(appController.folders) { folder in
                        FolderRowView(folder: folder, status: appController.status(for: folder))
                            .tag(folder.id)
                    }
                }
                .listStyle(.inset)
                .frame(maxHeight: .infinity)
            }

            HStack {
                Button("Add Folder") {
                    appController.addFolder()
                }

                Button("Remove") {
                    guard let selectedFolderID else {
                        return
                    }
                    appController.removeFolder(id: selectedFolderID)
                    self.selectedFolderID = nil
                }
                .disabled(selectedFolderID == nil)

                Divider()
                    .frame(height: 20)

                Button("Move Up") {
                    guard let selectedFolderID else {
                        return
                    }
                    appController.moveFolderUp(id: selectedFolderID)
                }
                .disabled(!canMoveSelectedFolderUp)

                Button("Move Down") {
                    guard let selectedFolderID else {
                        return
                    }
                    appController.moveFolderDown(id: selectedFolderID)
                }
                .disabled(!canMoveSelectedFolderDown)

                Spacer()

                Button("Refresh Now") {
                    appController.refreshIndexNow()
                }
            }
        }
        .padding(20)
        .frame(minWidth: 560, minHeight: 420)
    }

    private var canMoveSelectedFolderUp: Bool {
        guard let selectedFolderID,
              let index = appController.folders.firstIndex(where: { $0.id == selectedFolderID }) else {
            return false
        }
        return index > 0
    }

    private var canMoveSelectedFolderDown: Bool {
        guard let selectedFolderID,
              let index = appController.folders.firstIndex(where: { $0.id == selectedFolderID }) else {
            return false
        }
        return index < appController.folders.count - 1
    }
}

private struct FolderRowView: View {
    let folder: ConfiguredFolder
    let status: FolderScanStatus.State

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(folder.url.lastPathComponent)
                .font(.headline)

            Text(folder.url.path)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            switch status {
            case .available:
                Text("Ready")
                    .font(.caption)
                    .foregroundStyle(.green)
            case .unavailable(let message):
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
        .padding(.vertical, 4)
    }
}
