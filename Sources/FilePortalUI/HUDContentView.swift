import FilePortalKit
import SwiftUI

public struct HUDContentView: View {
    @ObservedObject private var viewModel: HUDViewModel
    private let onOpenSettings: () -> Void

    public init(viewModel: HUDViewModel, onOpenSettings: @escaping () -> Void) {
        self.viewModel = viewModel
        self.onOpenSettings = onOpenSettings
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header

            if viewModel.files.isEmpty {
                emptyState
            } else {
                fileList
            }

            if let diagnosticsSummary = viewModel.diagnosticsSummary, !diagnosticsSummary.isEmpty {
                Text(diagnosticsSummary)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(14)
        .frame(
            width: max(viewModel.panelSize.width - 16, 320),
            height: max(viewModel.panelSize.height - 16, 154),
            alignment: .topLeading
        )
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .padding(8)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text("File Portal")
                    .font(.headline)
                    .foregroundStyle(.primary)

                Text("Drag a file directly into your browser")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 12)

            Text(viewModel.shortcutDisplayName)
                .font(.caption.monospaced())
                .foregroundStyle(.secondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.thinMaterial, in: Capsule())
        }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("표시할 파일 없음")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)

            Text("등록된 폴더를 다시 확인하거나 새 폴더를 추가하세요.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Button("Open Settings") {
                onOpenSettings()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var fileList: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(viewModel.files) { file in
                    FileRowView(file: file)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct FileRowView: View {
    let file: IndexedFile

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(file.name)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)

            HStack(spacing: 8) {
                Text(file.parentFolderName)
                    .lineLimit(1)

                Circle()
                    .frame(width: 4, height: 4)

                Text(file.modifiedAt.formatted(date: .abbreviated, time: .shortened))
                    .lineLimit(1)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .onDrag {
            NSItemProvider(object: file.fileURL as NSURL)
        }
    }
}
