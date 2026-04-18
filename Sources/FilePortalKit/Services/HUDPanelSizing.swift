import CoreGraphics

public enum HUDPanelSizing {
    public static let minimumWidth: CGFloat = 760
    public static let horizontalInset: CGFloat = 32
    public static let minimumHeight: CGFloat = 700
    public static let maximumHeight: CGFloat = 1150

    public static func clampedWidth(preferredWidth: CGFloat?, visibleFrame: CGRect) -> CGFloat {
        let maximumWidth = max(minimumWidth, visibleFrame.width - horizontalInset)
        let proposedWidth = preferredWidth ?? minimumWidth
        return min(max(proposedWidth, minimumWidth), maximumWidth)
    }

    public static func panelHeight(forRowCount rowCount: Int) -> CGFloat {
        let clampedRowCount = max(rowCount, 1)
        return min(max(CGFloat(clampedRowCount) * 56 + 96, minimumHeight), maximumHeight)
    }

    public static func resizedFrame(
        originalFrame: CGRect,
        widthDelta: CGFloat,
        visibleFrame: CGRect
    ) -> CGRect {
        let width = clampedWidth(preferredWidth: originalFrame.width + widthDelta, visibleFrame: visibleFrame)
        return CGRect(origin: originalFrame.origin, size: CGSize(width: width, height: originalFrame.height))
    }
}
