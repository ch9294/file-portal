import CoreGraphics

public enum HUDPanelSizing {
    public static let minimumHeight: CGFloat = 700
    public static let maximumHeight: CGFloat = 1150

    public static func panelHeight(forRowCount rowCount: Int) -> CGFloat {
        let clampedRowCount = max(rowCount, 1)
        return min(max(CGFloat(clampedRowCount) * 56 + 96, minimumHeight), maximumHeight)
    }
}
