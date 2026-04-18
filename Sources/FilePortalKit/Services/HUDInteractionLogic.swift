import Foundation

public enum HUDInteractionLogic {
    public static func selectionAfterClick(
        currentSelectedFileIDs: Set<String>,
        clickedFileID: String,
        commandPressed: Bool
    ) -> Set<String> {
        if commandPressed {
            var nextSelectedFileIDs = currentSelectedFileIDs

            if !nextSelectedFileIDs.insert(clickedFileID).inserted {
                nextSelectedFileIDs.remove(clickedFileID)
            }

            return nextSelectedFileIDs
        }

        return [clickedFileID]
    }

    public static func selectionAfterDragStart(
        currentSelectedFileIDs: Set<String>,
        draggedFileID: String
    ) -> Set<String> {
        if currentSelectedFileIDs.contains(draggedFileID) {
            return currentSelectedFileIDs
        }

        return [draggedFileID]
    }

    public static func dragPayload(
        files: [IndexedFile],
        selectedFileIDs: Set<String>,
        draggedFileID: String
    ) -> [IndexedFile] {
        let effectiveSelectedFileIDs = selectionAfterDragStart(
            currentSelectedFileIDs: selectedFileIDs,
            draggedFileID: draggedFileID
        )

        return files.filter { effectiveSelectedFileIDs.contains($0.id) }
    }

    public static func previewState(
        files: [IndexedFile],
        selectedFileIDs: Set<String>,
        hoveredFileID: String?,
        classifier: PreviewClassifier = PreviewClassifier()
    ) -> HUDPreviewState {
        if let hoveredFile = file(withID: hoveredFileID, in: files) {
            return previewState(for: hoveredFile, classifier: classifier)
        }

        let selectedFiles = files.filter { selectedFileIDs.contains($0.id) }

        switch selectedFiles.count {
        case 0:
            return .none
        case 1:
            return previewState(for: selectedFiles[0], classifier: classifier)
        default:
            return .multiSelectionSummary(
                count: selectedFiles.count,
                primaryFileID: selectedFiles.first?.id
            )
        }
    }

    public static func primaryPreviewFile(
        files: [IndexedFile],
        previewState: HUDPreviewState
    ) -> IndexedFile? {
        switch previewState {
        case .none, .multiSelectionSummary:
            return nil
        case .unsupported(let fileID),
             .image(let fileID),
             .pdf(let fileID),
             .video(let fileID):
            return file(withID: fileID, in: files)
        }
    }

    private static func previewState(
        for file: IndexedFile,
        classifier: PreviewClassifier
    ) -> HUDPreviewState {
        switch classifier.kind(for: file.fileURL) {
        case .image:
            return .image(fileID: file.id)
        case .pdf:
            return .pdf(fileID: file.id)
        case .video:
            return .video(fileID: file.id)
        case .unsupported:
            return .unsupported(fileID: file.id)
        }
    }

    private static func file(withID fileID: String?, in files: [IndexedFile]) -> IndexedFile? {
        guard let fileID else {
            return nil
        }

        return files.first(where: { $0.id == fileID })
    }
}
