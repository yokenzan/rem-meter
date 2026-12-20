import CoreGraphics

public enum BarPosition: String, CaseIterable, Decodable {
    case right = "Right"
    case left = "Left"
    case top = "Top"
    case bottom = "Bottom"

    public var isVertical: Bool { self == .right || self == .left }

    /// Calculates a rectangle in the specification's top-left coordinate system.
    public func frame(
        in area: CGRect,
        thickness: CGFloat = 20,
        lengthRatio: CGFloat = 0.8,
        margin: CGFloat = 10
    ) -> CGRect {
        if isVertical {
            let height = area.height * lengthRatio
            let x = self == .right ? area.maxX - thickness - margin : area.minX + margin
            return CGRect(x: x, y: area.midY - height / 2, width: thickness, height: height)
        }
        let width = area.width * lengthRatio
        let y = self == .bottom ? area.maxY - thickness - margin : area.minY + margin
        return CGRect(x: area.midX - width / 2, y: y, width: width, height: thickness)
    }
}
