import SwiftUI

struct PoiPinView: View {
    let node: Node
    let isStart: Bool
    let isDestination: Bool
    let showLabel: Bool

    private var pinColor: Color {
        if isStart { return .green }
        if isDestination { return .red }
        return .blue
    }

    private var symbol: String {
        if isStart { return "s.circle.fill" }
        if isDestination { return "d.circle.fill" }
        return "mappin.circle.fill"
    }

    var body: some View {
        VStack(spacing: 2) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(pinColor)
                .shadow(radius: 1)

            if showLabel || isStart || isDestination {
                Text(node.name)
                    .font(.caption2)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 2)
                    .background(.thinMaterial, in: Capsule())
                    .lineLimit(1)
            }
        }
        .padding(8)
        .contentShape(Rectangle())
    }
}
