import Foundation

public struct FileIndexService: Sendable {
    public init() {}

    public func indexFiles(in folders: [ConfiguredFolder], limit: Int) throws -> [IndexedFile] {
        scanFolders(folders, limit: limit).files
    }

    public func scanFolders(_ folders: [ConfiguredFolder], limit: Int) -> FileIndexSnapshot {
        let resourceKeys: Set<URLResourceKey> = [
            .isRegularFileKey,
            .contentModificationDateKey,
            .fileSizeKey,
            .isDirectoryKey,
            .isReadableKey
        ]

        let perFolderResults = folders.map { folder in
            scanFolder(folder, resourceKeys: resourceKeys)
        }

        let files = perFolderResults
            .flatMap(\.files)
            .sorted(by: { $0.modifiedAt > $1.modifiedAt })

        return FileIndexSnapshot(
            files: Array(files.prefix(limit)),
            statuses: perFolderResults.map(\.status)
        )
    }

    private func scanFolder(_ folder: ConfiguredFolder, resourceKeys: Set<URLResourceKey>) -> (files: [IndexedFile], status: FolderScanStatus) {
        guard let rootValues = try? folder.url.resourceValues(forKeys: [.isDirectoryKey, .isReadableKey]),
              rootValues.isDirectory == true else {
            return (
                [],
                FolderScanStatus(id: folder.id, folderURL: folder.url, state: .unavailable("Folder is missing or not a directory"))
            )
        }

        guard rootValues.isReadable == true else {
            return (
                [],
                FolderScanStatus(id: folder.id, folderURL: folder.url, state: .unavailable("Folder is not readable"))
            )
        }

        guard let enumerator = FileManager.default.enumerator(
            at: folder.url,
            includingPropertiesForKeys: Array(resourceKeys),
            options: [.skipsHiddenFiles, .skipsPackageDescendants],
            errorHandler: { _, _ in true }
        ) else {
            return (
                [],
                FolderScanStatus(id: folder.id, folderURL: folder.url, state: .unavailable("Folder could not be scanned"))
            )
        }

        let folderName = folder.url.lastPathComponent.isEmpty ? folder.url.path : folder.url.lastPathComponent

        var files: [IndexedFile] = []

        for case let fileURL as URL in enumerator {
            guard let values = try? fileURL.resourceValues(forKeys: resourceKeys),
                  values.isRegularFile == true else {
                continue
            }

            files.append(
                IndexedFile(
                    id: fileURL.path,
                    fileURL: fileURL,
                    name: fileURL.lastPathComponent,
                    parentFolderID: folder.id,
                    parentFolderName: folderName,
                    modifiedAt: values.contentModificationDate ?? .distantPast,
                    size: values.fileSize.map(Int64.init)
                )
            )
        }

        return (
            files,
            FolderScanStatus(id: folder.id, folderURL: folder.url, state: .available)
        )
    }
}
