import AppKit
import AVKit
import FilePortalKit
import PDFKit
import SwiftUI

public struct PreviewPopupContentView: View {
    private let file: IndexedFile

    public init(file: IndexedFile) {
        self.file = file
    }

    public var body: some View {
        switch PreviewClassifier().kind(for: file.fileURL) {
        case .image:
            imagePopup
        case .pdf:
            pdfPopup
        case .video:
            videoPopup
        case .unsupported:
            unsupportedPopup
        }
    }

    @ViewBuilder
    private var imagePopup: some View {
        if let image = NSImage(contentsOf: file.fileURL) {
            Image(nsImage: image)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.black.opacity(0.04))
        } else {
            popupMessage(title: "이미지를 불러올 수 없음", message: file.name)
        }
    }

    private var pdfPopup: some View {
        VStack(alignment: .leading, spacing: 10) {
            previewTitle(for: file)

            switch PDFPreviewInspector.inspect(fileURL: file.fileURL) {
            case .available:
                PDFPreviewView(fileURL: file.fileURL)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            case .passwordProtected:
                popupMessage(title: "암호로 보호된 PDF", message: file.name)
            case .unreadable:
                popupMessage(title: "PDF를 열 수 없음", message: file.name)
            }
        }
        .padding(12)
    }

    private var videoPopup: some View {
        VideoPreviewView(fileURL: file.fileURL)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.black)
    }

    private var unsupportedPopup: some View {
        popupMessage(title: "미리보기 지원 안 함", message: file.name)
            .padding(14)
    }

    private func popupMessage(title: String, message: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            FileIconView(fileURL: file.fileURL)
                .frame(width: 56, height: 56)

            Text(title)
                .font(.headline)
                .foregroundStyle(.primary)

            Text(message)
                .font(.callout)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func previewTitle(for file: IndexedFile) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(file.name)
                .font(.headline)
                .foregroundStyle(.primary)
                .lineLimit(1)

            Text(file.parentFolderName)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }
}

public struct PreviewPaneView: View {
    @ObservedObject private var viewModel: HUDViewModel

    public init(viewModel: HUDViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header

            Group {
                switch viewModel.previewState {
                case .none:
                    placeholder(
                        title: "미리보기 대기 중",
                        message: "파일에 마우스를 올리면 오른쪽에 미리보기가 나타납니다."
                    )
                case .multiSelectionSummary(let count, let primaryFileID):
                    multiSelectionSummary(count: count, primaryFileID: primaryFileID)
                case .unsupported:
                    if let file = viewModel.primaryPreviewFile {
                        unsupportedPreview(for: file)
                    } else {
                        placeholder(
                            title: "미리보기 없음",
                            message: "선택된 파일을 다시 확인하세요."
                        )
                    }
                case .image:
                    if let file = viewModel.primaryPreviewFile {
                        imagePreview(for: file)
                    } else {
                        placeholder(title: "이미지 미리보기 없음", message: "파일을 다시 선택해 주세요.")
                    }
                case .pdf:
                    if let file = viewModel.primaryPreviewFile {
                        pdfPreview(for: file)
                    } else {
                        placeholder(title: "PDF 미리보기 없음", message: "파일을 다시 선택해 주세요.")
                    }
                case .video:
                    if let file = viewModel.primaryPreviewFile {
                        videoPreview(for: file)
                    } else {
                        placeholder(title: "동영상 미리보기 없음", message: "파일을 다시 선택해 주세요.")
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(14)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("미리보기")
                .font(.headline)
                .foregroundStyle(.primary)

            Text(headerDescription)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
    }

    private var headerDescription: String {
        switch viewModel.previewState {
        case .none:
            return "이미지, PDF, 동영상을 즉시 확인할 수 있습니다."
        case .multiSelectionSummary(let count, _):
            return "\(count)개 파일이 선택되었습니다."
        case .unsupported:
            return "이 형식은 상세 미리보기를 지원하지 않습니다."
        case .image:
            return "이미지를 비율에 맞춰 표시합니다."
        case .pdf:
            return "PDF 첫 페이지를 읽기 전용으로 표시합니다."
        case .video:
            return "동영상은 무음으로 자동 재생됩니다."
        }
    }

    private func placeholder(title: String, message: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: "sparkles.rectangle.stack")
                .font(.system(size: 32, weight: .medium))
                .foregroundStyle(.secondary)

            Text(title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.primary)

            Text(message)
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func multiSelectionSummary(count: Int, primaryFileID: String?) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: "square.stack.3d.up.fill")
                .font(.system(size: 34, weight: .medium))
                .foregroundStyle(Color.accentColor)

            Text("\(count)개 파일 선택됨")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.primary)

            if let primaryFileID,
               let primaryFile = viewModel.files.first(where: { $0.id == primaryFileID }) {
                Text("대표 파일: \(primaryFile.name)")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Text("선택된 항목 중 하나에 다시 마우스를 올리면 개별 미리보기가 우선 표시됩니다.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func unsupportedPreview(for file: IndexedFile) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            FileIconView(fileURL: file.fileURL)
                .frame(width: 72, height: 72)

            Text(file.name)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(2)

            Text("미리보기 지원 안 함")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            Text(file.parentFolderName)
                .font(.callout)
                .foregroundStyle(.secondary)

            Text("이 파일은 목록에서 바로 드래그해 첨부할 수 있습니다.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func imagePreview(for file: IndexedFile) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            previewTitle(for: file)

            if let image = NSImage(contentsOf: file.fileURL) {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            } else {
                placeholder(title: "이미지를 불러올 수 없음", message: "파일 내용을 다시 확인하세요.")
            }
        }
    }

    private func pdfPreview(for file: IndexedFile) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            previewTitle(for: file)

            switch PDFPreviewInspector.inspect(fileURL: file.fileURL) {
            case .available:
                PDFPreviewView(fileURL: file.fileURL)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            case .passwordProtected:
                passwordProtectedPDFPreview(for: file)
            case .unreadable:
                placeholder(title: "PDF를 열 수 없음", message: "파일 내용을 다시 확인하세요.")
            }
        }
    }

    private func videoPreview(for file: IndexedFile) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            previewTitle(for: file)

            VideoPreviewView(fileURL: file.fileURL)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                .frame(minHeight: 280)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    private func previewTitle(for file: IndexedFile) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(file.name)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(2)

            Text(file.parentFolderName)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    private func passwordProtectedPDFPreview(for file: IndexedFile) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: "lock.doc")
                .font(.system(size: 34, weight: .medium))
                .foregroundStyle(Color.accentColor)

            Text("암호로 보호된 PDF")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.primary)

            Text(file.name)
                .font(.callout)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            Text("HUD 안에서는 암호 입력 UI를 열지 않고, 파일 정보만 표시합니다. 필요하면 Finder나 기본 PDF 앱에서 열어 주세요.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct FileIconView: NSViewRepresentable {
    let fileURL: URL

    func makeNSView(context: Context) -> NSImageView {
        let imageView = NSImageView(frame: .zero)
        imageView.imageScaling = .scaleProportionallyUpOrDown
        return imageView
    }

    func updateNSView(_ nsView: NSImageView, context: Context) {
        let image = NSWorkspace.shared.icon(forFile: fileURL.path)
        image.size = NSSize(width: 72, height: 72)
        nsView.image = image
    }
}

private struct PDFPreviewView: NSViewRepresentable {
    let fileURL: URL

    func makeNSView(context: Context) -> PDFView {
        let view = PDFView(frame: .zero)
        view.autoScales = true
        view.displayMode = .singlePage
        view.displaysPageBreaks = false
        view.backgroundColor = .clear
        return view
    }

    func updateNSView(_ nsView: PDFView, context: Context) {
        guard context.coordinator.currentURL != fileURL else {
            return
        }

        nsView.document = PDFDocument(url: fileURL)
        nsView.goToFirstPage(nil)
        context.coordinator.currentURL = fileURL
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    final class Coordinator {
        var currentURL: URL?
    }
}

private struct VideoPreviewView: NSViewRepresentable {
    let fileURL: URL

    func makeNSView(context: Context) -> AVPlayerView {
        let view = AVPlayerView(frame: .zero)
        view.controlsStyle = .none
        view.showsFrameSteppingButtons = false
        view.videoGravity = .resizeAspect
        return view
    }

    func updateNSView(_ nsView: AVPlayerView, context: Context) {
        context.coordinator.attachPlayer(to: nsView, fileURL: fileURL)
    }

    static func dismantleNSView(_ nsView: AVPlayerView, coordinator: Coordinator) {
        coordinator.stopPlayback()
        nsView.player = nil
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    @MainActor
    final class Coordinator {
        private var currentURL: URL?
        private var player: AVQueuePlayer?
        private var looper: AVPlayerLooper?

        func attachPlayer(to view: AVPlayerView, fileURL: URL) {
            guard currentURL != fileURL else {
                player?.isMuted = true
                player?.play()
                view.player = player
                return
            }

            stopPlayback()

            let item = AVPlayerItem(url: fileURL)
            let player = AVQueuePlayer()
            player.actionAtItemEnd = .none
            player.isMuted = true

            looper = AVPlayerLooper(player: player, templateItem: item)

            view.player = player
            self.player = player
            currentURL = fileURL
            player.playImmediately(atRate: 1.0)
        }

        func stopPlayback() {
            player?.pause()
            player?.removeAllItems()
            looper = nil
            player = nil
            currentURL = nil
        }
    }
}
