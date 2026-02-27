import CoreGraphics

enum CanvasGeometry {
    static func point(
        for node: Node,
        in rect: CGRect,
        padding: CGFloat = 20
    ) -> CGPoint {
        let width = max(rect.width - (padding * 2), 1)
        let height = max(rect.height - (padding * 2), 1)
        return CGPoint(
            x: padding + (CGFloat(node.x) * width),
            y: padding + (CGFloat(node.y) * height)
        )
    }
}
