import FilePortalKit
import SwiftUI

struct FilePortalSettingsView: View {
    @ObservedObject var appController: AppController

    @State private var selectedFolderID: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("폴더 목록")
                    .font(.title2.weight(.semibold))

                Text("이 폴더들의 파일이 HUD에 표시됩니다. 현재 단축키: \(appController.shortcutDisplayName)")
                    .foregroundStyle(.secondary)
            }

            if appController.folders.isEmpty {
                ContentUnavailableView(
                    "추가된 폴더가 없습니다",
                    systemImage: "folder.badge.plus",
                    description: Text("브라우저에 자주 첨부하는 파일이 들어 있는 폴더를 하나 이상 추가하세요.")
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
                Button("폴더 추가") {
                    appController.addFolder()
                }

                Button("삭제") {
                    guard let selectedFolderID else {
                        return
                    }
                    appController.removeFolder(id: selectedFolderID)
                    self.selectedFolderID = nil
                }
                .disabled(selectedFolderID == nil)

                Divider()
                    .frame(height: 20)

                Button("위로 이동") {
                    guard let selectedFolderID else {
                        return
                    }
                    appController.moveFolderUp(id: selectedFolderID)
                }
                .disabled(!canMoveSelectedFolderUp)

                Button("아래로 이동") {
                    guard let selectedFolderID else {
                        return
                    }
                    appController.moveFolderDown(id: selectedFolderID)
                }
                .disabled(!canMoveSelectedFolderDown)

                Spacer()

                Button("지금 새로고침") {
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
                Text("준비됨")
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
