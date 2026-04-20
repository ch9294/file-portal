import Foundation

public enum HUDFileFilter: String, Codable, CaseIterable, Equatable, Sendable {
    case all
    case image
    case video
    case pdf
    case text
    case other

    public var title: String {
        switch self {
        case .all:
            return "전체"
        case .image:
            return "이미지"
        case .video:
            return "동영상"
        case .pdf:
            return "PDF"
        case .text:
            return "텍스트"
        case .other:
            return "기타"
        }
    }

    public func includes(_ file: IndexedFile) -> Bool {
        switch self {
        case .all:
            return true
        case .image:
            return file.category == .image
        case .video:
            return file.category == .video
        case .pdf:
            return file.category == .pdf
        case .text:
            return file.category == .text
        case .other:
            return file.category == .other
        }
    }
}
