import Foundation

public struct FileIndexService: Sendable {
    private let previewClassifier = PreviewClassifier()

    public init() {}

    public func indexFiles(in folders: [ConfiguredFolder], limit: Int? = nil) throws -> [IndexedFile] {
        scanFolders(folders, limit: limit).files
    }

    public func scanFolders(_ folders: [ConfiguredFolder], limit: Int? = nil) -> FileIndexSnapshot {
        let resourceKeys: Set<URLResourceKey> = [
            .isRegularFileKey,
            .creationDateKey,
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
            .sorted(by: sortByModifiedDateDescending)

        return FileIndexSnapshot(
            files: applyLimit(limit, to: files),
            statuses: perFolderResults.map(\.status)
        )
    }

    private func scanFolder(_ folder: ConfiguredFolder, resourceKeys: Set<URLResourceKey>) -> (files: [IndexedFile], status: FolderScanStatus) {
        guard let rootValues = try? folder.url.resourceValues(forKeys: [.isDirectoryKey, .isReadableKey]),
              rootValues.isDirectory == true else {
            return (
                [],
                FolderScanStatus(id: folder.id, folderURL: folder.url, state: .unavailable("폴더가 없거나 폴더가 아닙니다"))
            )
        }

        guard rootValues.isReadable == true else {
            return (
                [],
                FolderScanStatus(id: folder.id, folderURL: folder.url, state: .unavailable("폴더를 읽을 수 없습니다"))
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
                FolderScanStatus(id: folder.id, folderURL: folder.url, state: .unavailable("폴더를 스캔할 수 없습니다"))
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
                    createdAt: values.creationDate ?? values.contentModificationDate ?? .distantPast,
                    modifiedAt: values.contentModificationDate ?? .distantPast,
                    category: previewClassifier.category(for: fileURL),
                    size: values.fileSize.map(Int64.init)
                )
            )
        }

        return (
            files,
            FolderScanStatus(id: folder.id, folderURL: folder.url, state: .available)
        )
    }

    private func applyLimit(_ limit: Int?, to files: [IndexedFile]) -> [IndexedFile] {
        guard let limit else {
            return files
        }

        return Array(files.prefix(limit))
    }

    private func sortByModifiedDateDescending(lhs: IndexedFile, rhs: IndexedFile) -> Bool {
        if lhs.modifiedAt != rhs.modifiedAt {
            return lhs.modifiedAt > rhs.modifiedAt
        }

        return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
    }
}
