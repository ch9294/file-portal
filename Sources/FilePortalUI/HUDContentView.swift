import AppKit
import FilePortalKit
import SwiftUI

public struct HUDContentView: View {
    @ObservedObject private var viewModel: HUDViewModel
    private let onOpenSettings: () -> Void
    private let onResizeDragChanged: (CGFloat) -> Void
    private let onResizeDragEnded: () -> Void

    public init(
        viewModel: HUDViewModel,
        onOpenSettings: @escaping () -> Void,
        onResizeDragChanged: @escaping (CGFloat) -> Void = { _ in },
        onResizeDragEnded: @escaping () -> Void = {}
    ) {
        self.viewModel = viewModel
        self.onOpenSettings = onOpenSettings
        self.onResizeDragChanged = onResizeDragChanged
        self.onResizeDragEnded = onResizeDragEnded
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
        .overlay(alignment: .bottomTrailing) {
            resizeHandle
                .padding(.trailing, 14)
                .padding(.bottom, 14)
        }
        .padding(8)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text("파일 포털")
                    .font(.headline)
                    .foregroundStyle(.primary)

                Text("검색, 필터링, 정렬 후 바로 드래그하고 오른쪽에서 미리보세요")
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

    private var resizeHandle: some View {
        ResizeHandle(
            onChanged: onResizeDragChanged,
            onEnded: onResizeDragEnded
        )
    }

    private var listPane: some View {
        VStack(alignment: .leading, spacing: 12) {
            if viewModel.hasIndexedFiles {
                controlsBar
            }

            Group {
                if !viewModel.hasIndexedFiles {
                    emptyState
                } else if viewModel.displayedFiles.isEmpty {
                    noResultsState
                } else {
                    fileList
                }
            }
        }
        .frame(width: 330)
        .frame(maxHeight: .infinity, alignment: .topLeading)
        .padding(12)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var controlsBar: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("파일 검색", text: $viewModel.searchText)
                .textFieldStyle(.roundedBorder)

            HStack(spacing: 8) {
                filterMenu
                sortMenu

                Spacer(minLength: 0)

                Text("\(viewModel.displayedFiles.count) / \(viewModel.allFiles.count)")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var filterMenu: some View {
        Menu {
            ForEach(HUDFileFilter.allCases, id: \.self) { filter in
                Button {
                    viewModel.selectedFilter = filter
                } label: {
                    if viewModel.selectedFilter == filter {
                        Label(filter.title, systemImage: "checkmark")
                    } else {
                        Text(filter.title)
                    }
                }
            }
        } label: {
            controlPill(title: viewModel.selectedFilter.title, systemImage: "line.3.horizontal.decrease.circle")
        }
        .menuStyle(.borderlessButton)
    }

    private var sortMenu: some View {
        Menu {
            ForEach(HUDSortMode.allCases, id: \.self) { sortMode in
                Button {
                    viewModel.selectedSort = sortMode
                } label: {
                    if viewModel.selectedSort == sortMode {
                        Label(sortMode.title, systemImage: "checkmark")
                    } else {
                        Text(sortMode.title)
                    }
                }
            }
        } label: {
            controlPill(title: viewModel.selectedSort.title, systemImage: "arrow.up.arrow.down.circle")
        }
        .menuStyle(.borderlessButton)
    }

    private func controlPill(title: String, systemImage: String) -> some View {
        Label(title, systemImage: systemImage)
            .font(.caption.weight(.medium))
            .foregroundStyle(.primary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(.regularMaterial, in: Capsule())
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

    private var noResultsState: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("검색 결과 없음")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)

            Text("검색어를 바꾸거나 필터를 전체로 되돌려 보세요.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Button("필터 초기화") {
                viewModel.searchText = ""
                viewModel.selectedFilter = .all
                viewModel.selectedSort = .modifiedAt
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var fileList: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(viewModel.displayedFiles) { file in
                    FileRowView(file: file, viewModel: viewModel)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct ResizeHandle: View {
    let onChanged: (CGFloat) -> Void
    let onEnded: () -> Void

    var body: some View {
        Image(systemName: "arrow.left.and.right.righttriangle.left.righttriangle.right")
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.secondary)
            .frame(width: 26, height: 26)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        onChanged(value.translation.width)
                    }
                    .onEnded { _ in
                        onEnded()
                    }
            )
            .help("HUD 폭 조절")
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
        switch file.category {
        case .image:
            return "photo"
        case .pdf:
            return "doc.richtext"
        case .video:
            return "play.rectangle"
        case .text:
            return "doc.text"
        case .other:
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
