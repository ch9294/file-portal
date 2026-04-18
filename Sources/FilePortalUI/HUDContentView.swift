import AppKit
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
            content

            if let diagnosticsSummary = viewModel.diagnosticsSummary, !diagnosticsSummary.isEmpty {
                Text(diagnosticsSummary)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }
        }
        .padding(14)
        .frame(
            width: max(viewModel.panelSize.width - 16, 720),
            height: max(viewModel.panelSize.height - 16, 264),
            alignment: .topLeading
        )
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .padding(8)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text("파일 포털")
                    .font(.headline)
                    .foregroundStyle(.primary)

                Text("목록에서 선택하거나 드래그하고, 오른쪽에서 바로 미리보세요")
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

    private var content: some View {
        HStack(alignment: .top, spacing: 14) {
            listPane
            PreviewPaneView(viewModel: viewModel)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var listPane: some View {
        Group {
            if viewModel.files.isEmpty {
                emptyState
            } else {
                fileList
            }
        }
        .frame(width: 318)
        .frame(maxHeight: .infinity, alignment: .topLeading)
        .padding(12)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("표시할 파일 없음")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)

            Text("등록된 폴더를 다시 확인하거나 새 폴더를 추가하세요.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Button("설정 열기") {
                onOpenSettings()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var fileList: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(viewModel.files) { file in
                    FileRowView(file: file, viewModel: viewModel)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct FileRowView: View {
    let file: IndexedFile
    @ObservedObject var viewModel: HUDViewModel

    private var isSelected: Bool {
        viewModel.selectedFileIDs.contains(file.id)
    }

    private var isHovered: Bool {
        viewModel.hoveredFileID == file.id
    }

    private var previewKind: PreviewKind {
        PreviewClassifier().kind(for: file.fileURL)
    }

    var body: some View {
        ZStack {
            rowBody

            FileRowInteractionSurface(
                onHoverChanged: { isHovering in
                    viewModel.handleHover(for: file.id, isHovering: isHovering)
                },
                onClick: { commandPressed in
                    viewModel.handleClick(on: file.id, commandPressed: commandPressed)
                },
                dragPayloadProvider: {
                    viewModel.dragPayloadURLs(for: file.id)
                }
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var rowBody: some View {
        HStack(alignment: .top, spacing: 10) {
            previewBadge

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

            Spacer(minLength: 0)

            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(backgroundStyle, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(borderColor, lineWidth: isSelected || isHovered ? 1 : 0)
        }
    }

    private var previewBadge: some View {
        Image(systemName: badgeSymbolName)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(isSelected ? Color.accentColor : .secondary)
            .frame(width: 28, height: 28)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var badgeSymbolName: String {
        switch previewKind {
        case .image:
            return "photo"
        case .pdf:
            return "doc.richtext"
        case .video:
            return "play.rectangle"
        case .unsupported:
            return "doc"
        }
    }

    private var backgroundStyle: some ShapeStyle {
        if isSelected {
            return AnyShapeStyle(
                LinearGradient(
                    colors: [
                        Color.accentColor.opacity(0.28),
                        Color.accentColor.opacity(isHovered ? 0.18 : 0.12)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        }

        if isHovered {
            return AnyShapeStyle(.regularMaterial)
        }

        return AnyShapeStyle(.thinMaterial)
    }

    private var borderColor: Color {
        if isSelected {
            return .accentColor.opacity(0.55)
        }

        if isHovered {
            return .white.opacity(0.25)
        }

        return .clear
    }
}
