import AppKit
import AVKit
import CoreGraphics
import FilePortalKit
@_spi(Testing) import FilePortalUI
import Foundation
import PDFKit

@main
struct FilePortalChecks {
    static func main() throws {
        try testFolderStorePersistsMutations()
        try testFileIndexServiceRecursesSortsAndFiltersUnsupportedEntries()
        try testFileIndexServiceIndexesAllFilesWhenLimitIsUnlimited()
        try testFileIndexServiceReturnsRealConfiguredFolderFiles()
        try testPreviewClassifierDetectsSupportedKinds()
        try testPDFPreviewInspectorHandlesPasswordProtectedDocuments()
        try testSelectionLogicFollowsClickAndCommandClickRules()
        try testDragPayloadUsesCurrentSelectionOrDraggedFile()
        try testRowPointerInteractionDelaysClickUntilMouseUp()
        try testPreviewStateFallsBackFromHoverToSelectionSummary()
        try testHUDViewModelFiltersAndSortsDisplayedFiles()
        try testHUDViewModelDropsSelectionForFilteredOutFiles()
        try testHUDPanelSizingUsesTallerDefaultHeight()
        try testHUDPositionerDefaultsToPointerBottomRightOffset()
        try testHUDPositionerClampsInsideVisibleFrame()
        try testPreviewPopupPositionerPrefersRightSideAndFallsBackLeft()
        try testPreviewPopupSizingPreservesMediaAspectRatio()
        try testHUDHostingViewUsesSingleListPaneForFiles()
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

    private static func testFileIndexServiceIndexesAllFilesWhenLimitIsUnlimited() throws {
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
        let files = try service.indexFiles(in: [folder], limit: nil)

        try expect(files.count == 60, "Expected unlimited indexing to keep all files for HUD filtering")
        try expect(files.first?.name == "file-59.txt", "Expected newest file to remain first after limiting")
        try expect(files.last?.name == "file-0.txt", "Expected oldest file to remain when no HUD limit is applied")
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
        try expect(snapshot.files.first?.createdAt != nil, "Expected indexed file to expose a creation date")
        try expect(snapshot.files.first?.category == .pdf, "Expected indexed file to carry its category for HUD filtering")
    }

    private static func testPreviewClassifierDetectsSupportedKinds() throws {
        let classifier = PreviewClassifier()

        try expect(classifier.kind(for: URL(fileURLWithPath: "/tmp/photo.png")) == .image, "Expected PNG files to preview as images")
        try expect(classifier.kind(for: URL(fileURLWithPath: "/tmp/manual.pdf")) == .pdf, "Expected PDF files to preview as PDFs")
        try expect(classifier.kind(for: URL(fileURLWithPath: "/tmp/demo.mov")) == .video, "Expected MOV files to preview as videos")
        try expect(classifier.kind(for: URL(fileURLWithPath: "/tmp/archive.zip")) == .unsupported, "Expected unsupported files to fall back")
    }

    private static func testPDFPreviewInspectorHandlesPasswordProtectedDocuments() throws {
        let root = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }

        let plainPDF = root.appendingPathComponent("plain.pdf")
        let protectedPDF = root.appendingPathComponent("protected.pdf")

        try writePDF(to: plainPDF, userPassword: nil)
        try writePDF(to: protectedPDF, userPassword: "secret")

        try expect(
            PDFPreviewInspector.inspect(fileURL: plainPDF) == .available,
            "Expected plain PDFs to remain previewable"
        )
        try expect(
            PDFPreviewInspector.inspect(fileURL: protectedPDF) == .passwordProtected,
            "Expected password-protected PDFs to opt out of embedded PDFView rendering"
        )
    }

    private static func testSelectionLogicFollowsClickAndCommandClickRules() throws {
        let alphaID = "/tmp/alpha.png"
        let betaID = "/tmp/beta.pdf"
        let gammaID = "/tmp/gamma.mov"

        let firstSelection = HUDInteractionLogic.selectionAfterClick(
            currentSelectedFileIDs: [],
            clickedFileID: alphaID,
            commandPressed: false
        )
        try expect(firstSelection == [alphaID], "Expected a regular click to replace selection")

        let appendedSelection = HUDInteractionLogic.selectionAfterClick(
            currentSelectedFileIDs: firstSelection,
            clickedFileID: betaID,
            commandPressed: true
        )
        try expect(appendedSelection == [alphaID, betaID], "Expected Command-click to append selection")

        let toggledOffSelection = HUDInteractionLogic.selectionAfterClick(
            currentSelectedFileIDs: appendedSelection,
            clickedFileID: alphaID,
            commandPressed: true
        )
        try expect(toggledOffSelection == [betaID], "Expected Command-click on a selected row to toggle it off")

        let resetSelection = HUDInteractionLogic.selectionAfterClick(
            currentSelectedFileIDs: toggledOffSelection,
            clickedFileID: gammaID,
            commandPressed: false
        )
        try expect(resetSelection == [gammaID], "Expected a regular click to collapse selection back to the clicked row")
    }

    private static func testDragPayloadUsesCurrentSelectionOrDraggedFile() throws {
        let files = [
            sampleIndexedFile(named: "alpha.png"),
            sampleIndexedFile(named: "beta.pdf"),
            sampleIndexedFile(named: "gamma.mov")
        ]

        let selectedPayload = HUDInteractionLogic.dragPayload(
            files: files,
            selectedFileIDs: [files[0].id, files[2].id],
            draggedFileID: files[2].id
        )
        try expect(selectedPayload.map(\.id) == [files[0].id, files[2].id], "Expected dragging a selected row to include all selected files in HUD order")

        let singlePayload = HUDInteractionLogic.dragPayload(
            files: files,
            selectedFileIDs: [files[0].id, files[2].id],
            draggedFileID: files[1].id
        )
        try expect(singlePayload.map(\.id) == [files[1].id], "Expected dragging an unselected row to fall back to the dragged file only")
    }

    private static func testRowPointerInteractionDelaysClickUntilMouseUp() throws {
        var interaction = HUDRowPointerInteractionState()

        interaction.beginPress(commandPressed: true)
        try expect(
            interaction.finishPress() == true,
            "Expected a click without dragging to commit on mouse up with the original Command modifier"
        )

        interaction.beginPress(commandPressed: false)
        interaction.markDragStarted()
        try expect(
            interaction.finishPress() == nil,
            "Expected a drag gesture to avoid committing a click on mouse up"
        )
    }

    private static func testPreviewStateFallsBackFromHoverToSelectionSummary() throws {
        let files = [
            sampleIndexedFile(named: "alpha.png"),
            sampleIndexedFile(named: "beta.pdf"),
            sampleIndexedFile(named: "gamma.txt")
        ]

        let hoveredState = HUDInteractionLogic.previewState(
            files: files,
            selectedFileIDs: [files[1].id, files[2].id],
            hoveredFileID: files[0].id
        )
        try expect(hoveredState == .image(fileID: files[0].id), "Expected hover to override selection summary for preview")

        let singleSelectionState = HUDInteractionLogic.previewState(
            files: files,
            selectedFileIDs: [files[1].id],
            hoveredFileID: nil
        )
        try expect(singleSelectionState == .pdf(fileID: files[1].id), "Expected a single selected PDF to stay previewable without hover")

        let multiSelectionState = HUDInteractionLogic.previewState(
            files: files,
            selectedFileIDs: [files[1].id, files[2].id],
            hoveredFileID: nil
        )
        try expect(
            multiSelectionState == .multiSelectionSummary(count: 2, primaryFileID: files[1].id),
            "Expected multiple selected rows without hover to fall back to a summary state"
        )

        let unsupportedState = HUDInteractionLogic.previewState(
            files: files,
            selectedFileIDs: [files[2].id],
            hoveredFileID: nil
        )
        try expect(unsupportedState == .unsupported(fileID: files[2].id), "Expected unsupported file previews to expose fallback state")
    }

    @MainActor
    private static func testHUDViewModelFiltersAndSortsDisplayedFiles() throws {
        let files = [
            sampleIndexedFile(named: "zebra.mov", category: .video, createdAt: 30, modifiedAt: 200),
            sampleIndexedFile(named: "alpha.txt", category: .text, createdAt: 20, modifiedAt: 100),
            sampleIndexedFile(named: "manual.pdf", category: .pdf, createdAt: 10, modifiedAt: 300),
        ]

        let viewModel = HUDViewModel(
            files: files,
            shortcutDisplayName: "⌥⌘G",
            diagnosticsSummary: "files=3",
            panelSize: CGSize(width: 760, height: 320)
        )

        try expect(viewModel.displayedFiles.map(\.name) == ["manual.pdf", "zebra.mov", "alpha.txt"], "Expected HUD default sort to remain newest modified first")

        viewModel.searchText = "a"
        try expect(viewModel.displayedFiles.map(\.name) == ["manual.pdf", "zebra.mov", "alpha.txt"], "Expected live search to match file names case-insensitively")

        viewModel.selectedFilter = .text
        try expect(viewModel.displayedFiles.map(\.name) == ["alpha.txt"], "Expected file type filter to narrow displayed files")

        viewModel.selectedSort = .name
        viewModel.selectedFilter = .all
        try expect(viewModel.displayedFiles.map(\.name) == ["alpha.txt", "manual.pdf", "zebra.mov"], "Expected name sort to use ascending localized order")
    }

    @MainActor
    private static func testHUDViewModelDropsSelectionForFilteredOutFiles() throws {
        let files = [
            sampleIndexedFile(named: "alpha.png", category: .image),
            sampleIndexedFile(named: "beta.txt", category: .text),
        ]

        let viewModel = HUDViewModel(
            files: files,
            shortcutDisplayName: "⌥⌘G",
            diagnosticsSummary: "files=2",
            panelSize: CGSize(width: 760, height: 320)
        )

        viewModel.handleClick(on: files[0].id, commandPressed: false)
        viewModel.handleHover(for: files[0].id, isHovering: true)
        try expect(viewModel.selectedFileIDs == [files[0].id], "Expected precondition selection to be set")

        viewModel.selectedFilter = .text
        try expect(viewModel.selectedFileIDs.isEmpty, "Expected filtered-out rows to be removed from selection")
        try expect(viewModel.hoveredFileID == nil, "Expected hover to reset when result set changes")
    }

    private static func testHUDPanelSizingUsesTallerDefaultHeight() throws {
        try expect(
            HUDPanelSizing.panelHeight(forRowCount: 1) == 700,
            "Expected the default HUD height to increase from 280pt to 700pt"
        )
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

    private static func testPreviewPopupPositionerPrefersRightSideAndFallsBackLeft() throws {
        let visibleFrame = CGRect(x: 0, y: 0, width: 900, height: 700)
        let popupSize = CGSize(width: 240, height: 180)

        let rightOrigin = HUDPreviewPopupLayout.panelOrigin(
            rowScreenFrame: CGRect(x: 120, y: 300, width: 280, height: 52),
            popupSize: popupSize,
            visibleFrame: visibleFrame
        )
        try expect(rightOrigin.x == 412, "Expected popup to appear to the right of a row when space is available")
        try expect(rightOrigin.y == 236, "Expected popup to vertically center beside the row")

        let leftOrigin = HUDPreviewPopupLayout.panelOrigin(
            rowScreenFrame: CGRect(x: 650, y: 300, width: 220, height: 52),
            popupSize: popupSize,
            visibleFrame: visibleFrame
        )
        try expect(leftOrigin.x == 398, "Expected popup to fall back to the left when the right side has no room")

        let clampedOrigin = HUDPreviewPopupLayout.panelOrigin(
            rowScreenFrame: CGRect(x: 120, y: 10, width: 280, height: 52),
            popupSize: popupSize,
            visibleFrame: CGRect(x: 0, y: 24, width: 900, height: 676)
        )
        try expect(clampedOrigin.y == 24, "Expected popup to clamp inside the visible frame vertically")
    }

    private static func testPreviewPopupSizingPreservesMediaAspectRatio() throws {
        let wideSize = HUDPreviewPopupLayout.mediaPanelSize(
            mediaSize: CGSize(width: 1920, height: 1080),
            maxSize: CGSize(width: 520, height: 420)
        )
        try expect(wideSize == CGSize(width: 520, height: 292.5), "Expected wide media popup to preserve 16:9 aspect ratio")

        let tallSize = HUDPreviewPopupLayout.mediaPanelSize(
            mediaSize: CGSize(width: 900, height: 1600),
            maxSize: CGSize(width: 520, height: 420)
        )
        try expect(tallSize == CGSize(width: 236.25, height: 420), "Expected tall media popup to preserve portrait aspect ratio")
    }

    @MainActor
    private static func testHUDHostingViewUsesSingleListPaneForFiles() throws {
        let viewModel = HUDViewModel(
            files: [sampleIndexedFile(named: "portfolio.pdf")],
            shortcutDisplayName: "⌥⌘G",
            diagnosticsSummary: "files=1",
            panelSize: CGSize(width: 420, height: 320)
        )
        let controller = HUDHostingViewController(viewModel: viewModel, onOpenSettings: {})
        controller.loadViewIfNeeded()
        controller.view.frame = CGRect(origin: .zero, size: viewModel.panelSize)
        controller.view.layoutSubtreeIfNeeded()

        try expect(controller.view.fittingSize.width < 620, "Expected HUD host to drop the old fixed two-column preview width")
        try expect(controller.view.fittingSize.height >= 260, "Expected non-empty HUD host to keep a visible preview height")
        try expect(controller.view.subviews.first?.frame.width == controller.view.bounds.width, "Expected hosting view to fill the HUD container width")
        try expect(controller.view.subviews.first?.frame.height == controller.view.bounds.height, "Expected hosting view to fill the HUD container height")
        try expect(controller.view.firstSubview(ofType: AVPlayerView.self) == nil, "Expected the main HUD to avoid embedding video preview views")
    }

    @MainActor
    private static func testHUDHostingViewFillsConfiguredPanelForEmptyState() throws {
        let viewModel = HUDViewModel(
            files: [],
            shortcutDisplayName: "⌥⌘G",
            diagnosticsSummary: "files=0",
            panelSize: CGSize(width: 420, height: 280)
        )
        let controller = HUDHostingViewController(viewModel: viewModel, onOpenSettings: {})
        controller.loadViewIfNeeded()
        controller.view.frame = CGRect(origin: .zero, size: viewModel.panelSize)
        controller.view.layoutSubtreeIfNeeded()

        try expect(controller.view.fittingSize.width < 620, "Expected empty-state HUD host to use the compact single-column width")
        try expect(controller.view.fittingSize.height >= 240, "Expected empty-state HUD host to keep a visible preview height")
    }

    private static func makeTemporaryDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private static func writePDF(to url: URL, userPassword: String?) throws {
        var mediaBox = CGRect(x: 0, y: 0, width: 320, height: 240)
        var options: [String: String] = [:]
        if let userPassword {
            options[kCGPDFContextUserPassword as String] = userPassword
            options[kCGPDFContextOwnerPassword as String] = "owner-\(userPassword)"
        }
        guard let consumer = CGDataConsumer(url: url as CFURL),
              let context = CGContext(
                consumer: consumer,
                mediaBox: &mediaBox,
                options.isEmpty ? nil : options as CFDictionary
              ) else {
            throw CheckFailure("Could not create PDF test fixture")
        }

        context.beginPDFPage(nil)
        context.setFillColor(NSColor.white.cgColor)
        context.fill(mediaBox)
        context.endPDFPage()
        context.closePDF()

        try expect(PDFDocument(url: url) != nil, "Expected generated PDF fixture to be readable by PDFKit")
    }

    private static func sampleIndexedFile(
        named name: String,
        category: IndexedFileCategory? = nil,
        createdAt: TimeInterval = 90,
        modifiedAt: TimeInterval = 100
    ) -> IndexedFile {
        IndexedFile(
            id: "/tmp/\(name)",
            fileURL: URL(fileURLWithPath: "/tmp/\(name)"),
            name: name,
            parentFolderID: UUID(),
            parentFolderName: "Samples",
            createdAt: Date(timeIntervalSince1970: createdAt),
            modifiedAt: Date(timeIntervalSince1970: modifiedAt),
            category: category ?? PreviewClassifier().category(for: URL(fileURLWithPath: "/tmp/\(name)")),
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

private extension NSView {
    func firstSubview<ViewType: NSView>(ofType type: ViewType.Type) -> ViewType? {
        if let view = self as? ViewType {
            return view
        }

        for subview in subviews {
            if let matchingView = subview.firstSubview(ofType: type) {
                return matchingView
            }
        }

        return nil
    }
}
