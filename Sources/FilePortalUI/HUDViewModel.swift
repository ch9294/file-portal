import CoreGraphics
import FilePortalKit
import Foundation

@MainActor
public final class HUDViewModel: ObservableObject {
    @Published public var files: [IndexedFile]
    @Published public var shortcutDisplayName: String
    @Published public var diagnosticsSummary: String?
    @Published public var panelSize: CGSize

    public init(
        files: [IndexedFile] = [],
        shortcutDisplayName: String = "",
        diagnosticsSummary: String? = nil,
        panelSize: CGSize = CGSize(width: 360, height: 170)
    ) {
        self.files = files
        self.shortcutDisplayName = shortcutDisplayName
        self.diagnosticsSummary = diagnosticsSummary
        self.panelSize = panelSize
    }

    public func update(
        files: [IndexedFile],
        shortcutDisplayName: String,
        diagnosticsSummary: String?,
        panelSize: CGSize
    ) {
        self.files = files
        self.shortcutDisplayName = shortcutDisplayName
        self.diagnosticsSummary = diagnosticsSummary
        self.panelSize = panelSize
    }
}
