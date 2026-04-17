import Foundation

public struct FolderScanStatus: Equatable, Identifiable, Sendable {
    public enum State: Equatable, Sendable {
        case available
        case unavailable(String)
    }

    public let id: UUID
    public let folderURL: URL
    public let state: State

    public init(id: UUID, folderURL: URL, state: State) {
        self.id = id
        self.folderURL = folderURL
        self.state = state
    }
}
