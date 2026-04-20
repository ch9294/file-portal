import Foundation

public enum IndexedFileCategory: String, Codable, CaseIterable, Equatable, Sendable {
    case image
    case video
    case pdf
    case text
    case other
}
