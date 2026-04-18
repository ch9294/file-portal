import Foundation
import PDFKit

public enum PDFPreviewAvailability: Equatable, Sendable {
    case available
    case passwordProtected
    case unreadable
}

public enum PDFPreviewInspector {
    public static func inspect(fileURL: URL) -> PDFPreviewAvailability {
        guard let document = PDFDocument(url: fileURL) else {
            return .unreadable
        }

        if document.isLocked {
            return .passwordProtected
        }

        return .available
    }
}
