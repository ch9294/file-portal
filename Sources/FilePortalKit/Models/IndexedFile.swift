import Foundation

public struct IndexedFile: Equatable, Identifiable, Sendable {
    public let id: String
    public let fileURL: URL
    public let name: String
    public let parentFolderID: UUID
    public let parentFolderName: String
    public let modifiedAt: Date
    public let size: Int64?

    public init(
        id: String,
        fileURL: URL,
        name: String,
        parentFolderID: UUID,
        parentFolderName: String,
        modifiedAt: Date,
        size: Int64?
    ) {
        self.id = id
        self.fileURL = fileURL
        self.name = name
        self.parentFolderID = parentFolderID
        self.parentFolderName = parentFolderName
        self.modifiedAt = modifiedAt
        self.size = size
    }
}
