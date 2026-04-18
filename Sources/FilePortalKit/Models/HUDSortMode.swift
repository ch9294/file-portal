import Foundation

public enum HUDSortMode: String, Codable, CaseIterable, Equatable, Sendable {
    case name
    case createdAt
    case modifiedAt

    public var title: String {
        switch self {
        case .name:
            return "이름순"
        case .createdAt:
            return "생성일순"
        case .modifiedAt:
            return "수정일순"
        }
    }
}
