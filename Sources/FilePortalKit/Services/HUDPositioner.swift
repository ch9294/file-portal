import CoreGraphics

public enum HUDPositioner {
    public static func panelOrigin(
        pointer: CGPoint,
        panelSize: CGSize,
        visibleFrame: CGRect,
        offset: CGFloat = 16
    ) -> CGPoint {
        let proposedX = pointer.x + offset
        let proposedY = pointer.y - panelSize.height - offset

        let clampedX = min(max(proposedX, visibleFrame.minX), visibleFrame.maxX - panelSize.width)
        let clampedY = min(max(proposedY, visibleFrame.minY), visibleFrame.maxY - panelSize.height)

        return CGPoint(x: clampedX, y: clampedY)
    }
}
