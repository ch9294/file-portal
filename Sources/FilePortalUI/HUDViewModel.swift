import CoreGraphics
import FilePortalKit
import Foundation

@MainActor
public final class HUDViewModel: ObservableObject {
    @Published public private(set) var allFiles: [IndexedFile]
    @Published public private(set) var displayedFiles: [IndexedFile]
    @Published public var shortcutDisplayName: String
    @Published public var diagnosticsSummary: String?
    @Published public var panelSize: CGSize
    @Published public var searchText: String = "" {
        didSet {
            guard searchText != oldValue else { return }
            applyPresentationState()
        }
    }
    @Published public var selectedFilter: HUDFileFilter = .all {
        didSet {
            guard selectedFilter != oldValue else { return }
            applyPresentationState()
        }
    }
    @Published public var selectedSort: HUDSortMode = .modifiedAt {
        didSet {
            guard selectedSort != oldValue else { return }
            applyPresentationState()
        }
    }
    @Published public private(set) var selectedFileIDs: Set<String>
    @Published public private(set) var hoveredFileID: String?
    @Published public private(set) var primaryPreviewFile: IndexedFile?
    @Published public private(set) var previewState: HUDPreviewState

    public var files: [IndexedFile] {
        displayedFiles
    }

    public var hasIndexedFiles: Bool {
        !allFiles.isEmpty
    }

    private let previewClassifier = PreviewClassifier()
    private var baseDiagnosticsSummary: String?

    public init(
        files: [IndexedFile] = [],
        shortcutDisplayName: String = "",
        diagnosticsSummary: String? = nil,
        panelSize: CGSize = CGSize(width: 760, height: HUDPanelSizing.minimumHeight),
        selectedFileIDs: Set<String> = [],
        hoveredFileID: String? = nil
    ) {
        self.allFiles = files
        self.displayedFiles = files
        self.shortcutDisplayName = shortcutDisplayName
        self.diagnosticsSummary = diagnosticsSummary
        self.panelSize = panelSize
        self.selectedFileIDs = selectedFileIDs
        self.hoveredFileID = hoveredFileID
        self.previewState = .none
        self.baseDiagnosticsSummary = diagnosticsSummary
        self.primaryPreviewFile = nil
        applyPresentationState()
    }

    public func update(
        files: [IndexedFile],
        shortcutDisplayName: String,
        diagnosticsSummary: String?,
        panelSize: CGSize
    ) {
        allFiles = files
        self.shortcutDisplayName = shortcutDisplayName
        baseDiagnosticsSummary = diagnosticsSummary
        self.panelSize = panelSize
        applyPresentationState()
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
            files: displayedFiles,
            selectedFileIDs: selectedFileIDs,
            draggedFileID: fileID
        ).map(\.fileURL)
    }

    public func clearInteractionState() {
        selectedFileIDs = []
        hoveredFileID = nil
        refreshDerivedState()
    }

    private func applyPresentationState() {
        displayedFiles = sort(filteredFiles(from: allFiles))

        let visibleFileIDs = Set(displayedFiles.map(\.id))
        selectedFileIDs = selectedFileIDs.intersection(visibleFileIDs)

        if let hoveredFileID, !visibleFileIDs.contains(hoveredFileID) {
            self.hoveredFileID = nil
        }

        refreshDerivedState()
    }

    private func filteredFiles(from files: [IndexedFile]) -> [IndexedFile] {
        let trimmedQuery = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

        return files.filter { file in
            guard selectedFilter.includes(file) else {
                return false
            }

            guard !trimmedQuery.isEmpty else {
                return true
            }

            return file.name.localizedCaseInsensitiveContains(trimmedQuery)
        }
    }

    private func sort(_ files: [IndexedFile]) -> [IndexedFile] {
        files.sorted(by: sortComparator)
    }

    private func sortComparator(lhs: IndexedFile, rhs: IndexedFile) -> Bool {
        switch selectedSort {
        case .name:
            let nameOrder = lhs.name.localizedStandardCompare(rhs.name)
            if nameOrder != .orderedSame {
                return nameOrder == .orderedAscending
            }

            return lhs.modifiedAt > rhs.modifiedAt
        case .createdAt:
            if lhs.createdAt != rhs.createdAt {
                return lhs.createdAt > rhs.createdAt
            }
        case .modifiedAt:
            if lhs.modifiedAt != rhs.modifiedAt {
                return lhs.modifiedAt > rhs.modifiedAt
            }
        }

        return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
    }

    private func refreshDerivedState() {
        previewState = HUDInteractionLogic.previewState(
            files: displayedFiles,
            selectedFileIDs: selectedFileIDs,
            hoveredFileID: hoveredFileID,
            classifier: previewClassifier
        )
        primaryPreviewFile = HUDInteractionLogic.primaryPreviewFile(
            files: displayedFiles,
            previewState: previewState
        )
        diagnosticsSummary = makeDiagnosticsSummary()
    }

    private func makeDiagnosticsSummary() -> String? {
        var parts: [String] = []

        if let baseDiagnosticsSummary, !baseDiagnosticsSummary.isEmpty {
            parts.append(baseDiagnosticsSummary)
        }

        parts.append("표시 \(displayedFiles.count)개 / 전체 \(allFiles.count)개")
        parts.append("선택 \(selectedFileIDs.count)개")

        if let hoveredFileID,
           let hoveredFile = displayedFiles.first(where: { $0.id == hoveredFileID }) {
            parts.append("호버 \(hoveredFile.name)")
        }

        if let previewKind = previewState.previewKind {
            parts.append("미리보기 \(previewKind.rawValue)")
        }

        return parts.isEmpty ? nil : parts.joined(separator: " | ")
    }
}
