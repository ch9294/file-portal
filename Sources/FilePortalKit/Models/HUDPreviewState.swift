import Foundation

public enum HUDPreviewState: Equatable, Sendable {
    case none
    case unsupported(fileID: String)
    case image(fileID: String)
    case pdf(fileID: String)
    case video(fileID: String)
    case multiSelectionSummary(count: Int, primaryFileID: String?)

    public var fileID: String? {
        switch self {
        case .unsupported(let fileID),
             .image(let fileID),
             .pdf(let fileID),
             .video(let fileID):
            fileID
        case .none, .multiSelectionSummary:
            nil
        }
    }

    public var previewKind: PreviewKind? {
        switch self {
        case .image:
            .image
        case .pdf:
            .pdf
        case .video:
            .video
        case .unsupported:
            .unsupported
        case .none, .multiSelectionSummary:
            nil
        }
    }
}
