import Foundation

public struct ConfiguredFolder: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let url: URL
    public let displayOrder: Int

    public init(id: UUID = UUID(), url: URL, displayOrder: Int) {
        self.id = id
        self.url = url
        self.displayOrder = displayOrder
    }
}
