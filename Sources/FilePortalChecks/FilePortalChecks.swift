import AppKit
import CoreGraphics
import FilePortalKit
import FilePortalUI
import Foundation

@main
struct FilePortalChecks {
    static func main() throws {
        try testFolderStorePersistsMutations()
        try testFileIndexServiceRecursesSortsAndFiltersUnsupportedEntries()
        try testFileIndexServiceAppliesGlobalLimit()
        try testFileIndexServiceReturnsRealConfiguredFolderFiles()
        try testHUDPositionerDefaultsToPointerBottomRightOffset()
        try testHUDPositionerClampsInsideVisibleFrame()
        try testHUDHostingViewFillsConfiguredPanelForFiles()
        try testHUDHostingViewFillsConfiguredPanelForEmptyState()
        print("All FilePortal checks passed")
    }

    private static func testFolderStorePersistsMutations() throws {
        let suiteName = "FilePortalChecks.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            throw CheckFailure("Could not create isolated UserDefaults suite")
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let folderA = URL(fileURLWithPath: "/tmp/a")
        let folderB = URL(fileURLWithPath: "/tmp/b")

        let store = FolderStore(defaults: defaults)
        store.addFolder(url: folderA)
        store.addFolder(url: folderB)
        store.moveFolders(fromOffsets: IndexSet(integer: 1), toOffset: 0)
        store.removeFolders(atOffsets: IndexSet(integer: 1))

        let reloaded = FolderStore(defaults: defaults)

        try expect(reloaded.settings.folders.count == 1, "Expected one persisted folder after reload")
        try expect(reloaded.settings.folders.first?.url == folderB, "Expected reloaded folder to keep moved order")
        try expect(reloaded.settings.folders.first?.displayOrder == 0, "Expected persisted display order to be normalized")
    }

    private static func testFileIndexServiceRecursesSortsAndFiltersUnsupportedEntries() throws {
        let root = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }

        let visibleSubdirectory = root.appendingPathComponent("nested")
        let hiddenDirectory = root.appendingPathComponent(".hidden")
        let packageDirectory = root.appendingPathComponent("Demo.app")

        try FileManager.default.createDirectory(at: visibleSubdirectory, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: hiddenDirectory, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: packageDirectory, withIntermediateDirectories: true)

        let olderFile = visibleSubdirectory.appendingPathComponent("older.txt")
        let newestFile = root.appendingPathComponent("newest.txt")
        let hiddenFile = root.appendingPathComponent(".secret.txt")
        let hiddenDirectoryFile = hiddenDirectory.appendingPathComponent("inside.txt")
        let packageFile = packageDirectory.appendingPathComponent("Contents.txt")

        try Data("old".utf8).write(to: olderFile)
        try Data("new".utf8).write(to: newestFile)
        try Data("hidden".utf8).write(to: hiddenFile)
        try Data("hidden-dir".utf8).write(to: hiddenDirectoryFile)
        try Data("package".utf8).write(to: packageFile)

        try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: 100)], ofItemAtPath: olderFile.path)
        try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: 200)], ofItemAtPath: newestFile.path)

        let folder = ConfiguredFolder(id: UUID(), url: root, displayOrder: 0)
        let service = FileIndexService()

        let files = try service.indexFiles(in: [folder], limit: 50)

        try expect(files.map(\.name) == ["newest.txt", "older.txt"], "Expected visible files to be sorted by modification date")
        try expect(files.first?.parentFolderID == folder.id, "Expected folder IDs to be preserved")
        try expect(files.first?.parentFolderName == root.lastPathComponent, "Expected parent folder name to reflect configured folder")
        try expect(!files.contains(where: { $0.name == ".secret.txt" }), "Expected hidden files to be excluded")
        try expect(!files.contains(where: { $0.name == "inside.txt" }), "Expected hidden directory contents to be excluded")
        try expect(!files.contains(where: { $0.name == "Contents.txt" }), "Expected package contents to be excluded")
    }

    private static func testFileIndexServiceAppliesGlobalLimit() throws {
        let root = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }

        for index in 0..<60 {
            let file = root.appendingPathComponent("file-\(index).txt")
            try Data("\(index)".utf8).write(to: file)
            try FileManager.default.setAttributes(
                [.modificationDate: Date(timeIntervalSince1970: TimeInterval(index))],
                ofItemAtPath: file.path
            )
        }

        let folder = ConfiguredFolder(id: UUID(), url: root, displayOrder: 0)
        let service = FileIndexService()
        let files = try service.indexFiles(in: [folder], limit: 50)

        try expect(files.count == 50, "Expected file list to honor the HUD limit")
        try expect(files.first?.name == "file-59.txt", "Expected newest file to remain first after limiting")
        try expect(files.last?.name == "file-10.txt", "Expected oldest retained file to be the 50th newest file")
    }

    private static func testFileIndexServiceReturnsRealConfiguredFolderFiles() throws {
        let root = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }

        let file = root.appendingPathComponent("resume.pdf")
        try Data("resume".utf8).write(to: file)

        let folder = ConfiguredFolder(id: UUID(), url: root, displayOrder: 0)
        let snapshot = FileIndexService().scanFolders([folder], limit: 50)

        try expect(snapshot.files.count == 1, "Expected a readable configured folder to produce at least one indexed file")
        try expect(snapshot.files.first?.name == "resume.pdf", "Expected indexed file metadata to flow into the HUD source list")
    }

    private static func testHUDPositionerDefaultsToPointerBottomRightOffset() throws {
        let origin = HUDPositioner.panelOrigin(
            pointer: CGPoint(x: 100, y: 200),
            panelSize: CGSize(width: 240, height: 300),
            visibleFrame: CGRect(x: 0, y: 0, width: 1440, height: 900)
        )

        try expect(origin.x == 116, "Expected default HUD origin x to offset 16pt from pointer")
        try expect(origin.y == 0, "Expected default HUD origin y to clamp at the bottom edge")
    }

    private static func testHUDPositionerClampsInsideVisibleFrame() throws {
        let origin = HUDPositioner.panelOrigin(
            pointer: CGPoint(x: 1430, y: 890),
            panelSize: CGSize(width: 300, height: 220),
            visibleFrame: CGRect(x: 0, y: 24, width: 1440, height: 876)
        )

        try expect(origin.x == 1140, "Expected HUD origin x to clamp inside the visible frame")
        try expect(origin.y == 654, "Expected HUD origin y to remain 16pt below the pointer when already inside the visible frame")
    }

    @MainActor
    private static func testHUDHostingViewFillsConfiguredPanelForFiles() throws {
        let viewModel = HUDViewModel(
            files: [sampleIndexedFile(named: "portfolio.pdf")],
            shortcutDisplayName: "⌥⌘G",
            diagnosticsSummary: "files=1",
            panelSize: CGSize(width: 360, height: 220)
        )
        let controller = HUDHostingViewController(viewModel: viewModel, onOpenSettings: {})
        controller.loadViewIfNeeded()
        controller.view.frame = CGRect(origin: .zero, size: viewModel.panelSize)
        controller.view.layoutSubtreeIfNeeded()

        try expect(controller.view.fittingSize.width >= 320, "Expected non-empty HUD host to keep a visible width")
        try expect(controller.view.fittingSize.height >= 180, "Expected non-empty HUD host to keep a visible height")
        try expect(controller.view.subviews.first?.frame.width == controller.view.bounds.width, "Expected hosting view to fill the HUD container width")
        try expect(controller.view.subviews.first?.frame.height == controller.view.bounds.height, "Expected hosting view to fill the HUD container height")
    }

    @MainActor
    private static func testHUDHostingViewFillsConfiguredPanelForEmptyState() throws {
        let viewModel = HUDViewModel(
            files: [],
            shortcutDisplayName: "⌥⌘G",
            diagnosticsSummary: "files=0",
            panelSize: CGSize(width: 360, height: 170)
        )
        let controller = HUDHostingViewController(viewModel: viewModel, onOpenSettings: {})
        controller.loadViewIfNeeded()
        controller.view.frame = CGRect(origin: .zero, size: viewModel.panelSize)
        controller.view.layoutSubtreeIfNeeded()

        try expect(controller.view.fittingSize.width >= 320, "Expected empty-state HUD host to keep a visible width")
        try expect(controller.view.fittingSize.height >= 150, "Expected empty-state HUD host to keep a visible height")
    }

    private static func makeTemporaryDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private static func sampleIndexedFile(named name: String) -> IndexedFile {
        IndexedFile(
            id: "/tmp/\(name)",
            fileURL: URL(fileURLWithPath: "/tmp/\(name)"),
            name: name,
            parentFolderID: UUID(),
            parentFolderName: "Samples",
            modifiedAt: Date(timeIntervalSince1970: 100),
            size: 1024
        )
    }

    private static func expect(_ condition: @autoclosure () -> Bool, _ message: String) throws {
        if !condition() {
            throw CheckFailure(message)
        }
    }
}

private struct CheckFailure: Error, CustomStringConvertible {
    let description: String

    init(_ description: String) {
        self.description = description
    }
}
