import Foundation

public struct HUDSelectionState: Equatable, Sendable {
    public var selectedFileIDs: Set<String>
    public var hoveredFileID: String?

    public init(selectedFileIDs: Set<String> = [], hoveredFileID: String? = nil) {
        self.selectedFileIDs = selectedFileIDs
        self.hoveredFileID = hoveredFileID
    }
}
