import AppKit
import FilePortalKit
import SwiftUI

@MainActor
public final class HUDHostingViewController: NSViewController {
    public let viewModel: HUDViewModel

    private let hostingView: NSHostingView<HUDContentView>
    private let onOpenSettings: () -> Void

    public init(
        viewModel: HUDViewModel,
        onOpenSettings: @escaping () -> Void,
        onPreviewHover: @escaping (IndexedFile?, CGRect?) -> Void = { _, _ in }
    ) {
        self.viewModel = viewModel
        self.onOpenSettings = onOpenSettings
        self.hostingView = NSHostingView(
            rootView: HUDContentView(
                viewModel: viewModel,
                onOpenSettings: onOpenSettings,
                onPreviewHover: onPreviewHover
            )
        )
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public override func loadView() {
        let container = NSView(frame: .zero)
        container.wantsLayer = true

        hostingView.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(hostingView)

        NSLayoutConstraint.activate([
            hostingView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            hostingView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            hostingView.topAnchor.constraint(equalTo: container.topAnchor),
            hostingView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        ])

        self.view = container
    }

    public func updateRootView() {}
}
