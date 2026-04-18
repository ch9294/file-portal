import CoreGraphics
import FilePortalKit
import Foundation

@MainActor
public final class HUDViewModel: ObservableObject {
    @Published public var files: [IndexedFile]
    @Published public var shortcutDisplayName: String
    @Published public var diagnosticsSummary: String?
    @Published public var panelSize: CGSize
    @Published public private(set) var selectedFileIDs: Set<String>
    @Published public private(set) var hoveredFileID: String?
    @Published public private(set) var primaryPreviewFile: IndexedFile?
    @Published public private(set) var previewState: HUDPreviewState

    private let previewClassifier = PreviewClassifier()
    private var baseDiagnosticsSummary: String?

    public init(
        files: [IndexedFile] = [],
        shortcutDisplayName: String = "",
        diagnosticsSummary: String? = nil,
        panelSize: CGSize = CGSize(width: 760, height: 280),
        selectedFileIDs: Set<String> = [],
        hoveredFileID: String? = nil
    ) {
        self.files = files
        self.shortcutDisplayName = shortcutDisplayName
        self.diagnosticsSummary = diagnosticsSummary
        self.panelSize = panelSize
        self.selectedFileIDs = selectedFileIDs
        self.hoveredFileID = hoveredFileID
        self.previewState = .none
        self.baseDiagnosticsSummary = diagnosticsSummary
        self.primaryPreviewFile = nil
        refreshDerivedState()
    }

    public func update(
        files: [IndexedFile],
        shortcutDisplayName: String,
        diagnosticsSummary: String?,
        panelSize: CGSize
    ) {
        self.files = files
        self.shortcutDisplayName = shortcutDisplayName
        baseDiagnosticsSummary = diagnosticsSummary
        self.panelSize = panelSize
        selectedFileIDs = selectedFileIDs.intersection(Set(files.map(\.id)))

        if let hoveredFileID, !files.contains(where: { $0.id == hoveredFileID }) {
            self.hoveredFileID = nil
        }

        refreshDerivedState()
    }

    public func handleClick(on fileID: String, commandPressed: Bool) {
        selectedFileIDs = HUDInteractionLogic.selectionAfterClick(
            currentSelectedFileIDs: selectedFileIDs,
            clickedFileID: fileID,
            commandPressed: commandPressed
        )
        refreshDerivedState()
    }

    public func handleHover(for fileID: String, isHovering: Bool) {
        if isHovering {
            hoveredFileID = fileID
        } else if hoveredFileID == fileID {
            hoveredFileID = nil
        }

        refreshDerivedState()
    }

    public func dragPayloadURLs(for fileID: String) -> [URL] {
        selectedFileIDs = HUDInteractionLogic.selectionAfterDragStart(
            currentSelectedFileIDs: selectedFileIDs,
            draggedFileID: fileID
        )
        refreshDerivedState()

        return HUDInteractionLogic.dragPayload(
            files: files,
            selectedFileIDs: selectedFileIDs,
            draggedFileID: fileID
        ).map(\.fileURL)
    }

    public func clearInteractionState() {
        selectedFileIDs = []
        hoveredFileID = nil
        refreshDerivedState()
    }

    private func refreshDerivedState() {
        previewState = HUDInteractionLogic.previewState(
            files: files,
            selectedFileIDs: selectedFileIDs,
            hoveredFileID: hoveredFileID,
            classifier: previewClassifier
        )
        primaryPreviewFile = HUDInteractionLogic.primaryPreviewFile(
            files: files,
            previewState: previewState
        )
        diagnosticsSummary = makeDiagnosticsSummary()
    }

    private func makeDiagnosticsSummary() -> String? {
        var parts: [String] = []

        if let baseDiagnosticsSummary, !baseDiagnosticsSummary.isEmpty {
            parts.append(baseDiagnosticsSummary)
        }

        parts.append("선택 \(selectedFileIDs.count)개")

        if let hoveredFileID,
           let hoveredFile = files.first(where: { $0.id == hoveredFileID }) {
            parts.append("호버 \(hoveredFile.name)")
        }

        if let previewKind = previewState.previewKind {
            parts.append("미리보기 \(previewKind.rawValue)")
        }

        return parts.isEmpty ? nil : parts.joined(separator: " | ")
    }
}
