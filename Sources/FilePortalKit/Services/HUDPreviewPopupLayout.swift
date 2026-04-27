import CoreGraphics

public enum HUDPreviewPopupLayout {
    public static let defaultGap: CGFloat = 12
    public static let defaultMediaMaxSize = CGSize(width: 520, height: 420)
    public static let defaultDocumentSize = CGSize(width: 420, height: 520)
    public static let defaultFallbackSize = CGSize(width: 320, height: 220)

    public static func panelOrigin(
        rowScreenFrame: CGRect,
        popupSize: CGSize,
        visibleFrame: CGRect,
        gap: CGFloat = defaultGap
    ) -> CGPoint {
        let rightX = rowScreenFrame.maxX + gap
        let leftX = rowScreenFrame.minX - popupSize.width - gap
        let proposedX = rightX + popupSize.width <= visibleFrame.maxX ? rightX : leftX
        let clampedX = min(max(proposedX, visibleFrame.minX), visibleFrame.maxX - popupSize.width)

        let centeredY = rowScreenFrame.midY - popupSize.height / 2
        let clampedY = min(max(centeredY, visibleFrame.minY), visibleFrame.maxY - popupSize.height)

        return CGPoint(x: clampedX, y: clampedY)
    }

    public static func mediaPanelSize(
        mediaSize: CGSize,
        maxSize: CGSize = defaultMediaMaxSize
    ) -> CGSize {
        guard mediaSize.width > 0, mediaSize.height > 0 else {
            return defaultFallbackSize
        }

        let scale = min(maxSize.width / mediaSize.width, maxSize.height / mediaSize.height, 1)
        return CGSize(
            width: rounded(mediaSize.width * scale),
            height: rounded(mediaSize.height * scale)
        )
    }

    private static func rounded(_ value: CGFloat) -> CGFloat {
        (value * 100).rounded() / 100
    }
}
