import Foundation

public struct FileIndexSnapshot: Equatable, Sendable {
    public let files: [IndexedFile]
    public let statuses: [FolderScanStatus]

    public init(files: [IndexedFile], statuses: [FolderScanStatus]) {
        self.files = files
        self.statuses = statuses
    }
}
