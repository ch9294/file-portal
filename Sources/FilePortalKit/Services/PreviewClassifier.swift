import Foundation
import UniformTypeIdentifiers

public struct PreviewClassifier: Sendable {
    public init() {}

    public func kind(for fileURL: URL) -> PreviewKind {
        switch category(for: fileURL) {
        case .image:
            return .image
        case .pdf:
            return .pdf
        case .video:
            return .video
        case .text, .other:
            return .unsupported
        }
    }

    public func category(for fileURL: URL) -> IndexedFileCategory {
        guard let contentType = contentType(for: fileURL) else {
            return .other
        }

        if contentType.conforms(to: .pdf) {
            return .pdf
        }

        if contentType.conforms(to: .image) {
            return .image
        }

        if contentType.conforms(to: .movie) || contentType.conforms(to: .video) || contentType.conforms(to: .audiovisualContent) {
            return .video
        }

        if contentType.conforms(to: .text) {
            return .text
        }

        return .other
    }

    private func contentType(for fileURL: URL) -> UTType? {
        if let contentType = try? fileURL.resourceValues(forKeys: [.contentTypeKey]).contentType {
            return contentType
        }

        guard !fileURL.pathExtension.isEmpty else {
            return nil
        }

        return UTType(filenameExtension: fileURL.pathExtension)
    }
}
