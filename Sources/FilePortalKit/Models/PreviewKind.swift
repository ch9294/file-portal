import Foundation

public enum PreviewKind: String, Codable, Equatable, Sendable {
    case image
    case pdf
    case video
    case unsupported
}
