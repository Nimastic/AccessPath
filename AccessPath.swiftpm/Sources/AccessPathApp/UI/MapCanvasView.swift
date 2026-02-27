import SwiftUI
import UIKit

struct MapCanvasView: View {
    let graph: CampusGraph
    let routeNodeIds: [String]
    let startId: String?
    let destinationId: String?
    let activeSelector: ActiveSelector
    let showCampusOverlay: Bool
    let showLandmarkLabels: Bool
    let overlayOpacity: Double
    let reduceMotion: Bool
    let onPOITap: (Node) -> Void

    @State private var routeDrawProgress: CGFloat = 1.0

    var body: some View {
        let overlayImage = loadOverlayImage()

        GeometryReader { proxy in
            let rect = CGRect(origin: .zero, size: proxy.size)
            let nodeById = graph.nodeById

            ZStack {
                RoundedRectangle(cornerRadius: 18)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.94, green: 0.97, blue: 0.99),
                                Color(red: 0.91, green: 0.95, blue: 0.98)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                if showCampusOverlay {
                    Group {
                        if let overlayImage {
                            Image(uiImage: overlayImage)
                                .resizable()
                                .scaledToFill()
                        } else {
                            CampusBackdropView(campusId: graph.campusId)
                        }
                    }
                    .opacity(overlayOpacity)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                }

                Canvas { context, size in
                    let canvasRect = CGRect(origin: .zero, size: size)

                    drawBaseEdges(in: &context, rect: canvasRect, nodeById: nodeById)
                    drawRoute(in: &context, rect: canvasRect, nodeById: nodeById)
                }

                ForEach(graph.poiNodes) { node in
                    let point = CanvasGeometry.point(for: node, in: rect)
                    Button {
                        onPOITap(node)
                    } label: {
                        PoiPinView(
                            node: node,
                            isStart: node.id == startId,
                            isDestination: node.id == destinationId,
                            showLabel: showLandmarkLabels
                        )
                    }
                    .buttonStyle(.plain)
                    .position(point)
                    .accessibilityLabel(accessibilityLabel(for: node))
                    .accessibilityHint("Double tap to select this location.")
                }
            }
            .onChange(of: routeNodeIds) { _, _ in
                animateRouteIfNeeded()
            }
            .onAppear {
                animateRouteIfNeeded()
            }
        }
        .frame(minHeight: 300, maxHeight: 360)
    }

    private func drawBaseEdges(
        in context: inout GraphicsContext,
        rect: CGRect,
        nodeById: [String: Node]
    ) {
        for edge in graph.edges {
            guard let path = edgePath(for: edge, rect: rect, nodeById: nodeById) else {
                continue
            }

            context.stroke(
                path,
                with: .color(edge.stairsCount > 0 ? Color.orange.opacity(0.32) : Color.gray.opacity(0.24)),
                style: StrokeStyle(
                    lineWidth: edge.stairsCount > 0 ? 2.2 : 1.7,
                    lineCap: .round,
                    lineJoin: .round,
                    dash: edge.stairsCount > 0 ? [4, 4] : []
                )
            )
        }
    }

    private func drawRoute(
        in context: inout GraphicsContext,
        rect: CGRect,
        nodeById: [String: Node]
    ) {
        guard routeNodeIds.count > 1 else { return }

        let points = routeNodeIds.compactMap { nodeId -> CGPoint? in
            guard let node = nodeById[nodeId] else { return nil }
            return CanvasGeometry.point(for: node, in: rect)
        }
        guard points.count > 1 else { return }

        var routePath = Path()
        routePath.move(to: points[0])
        for index in 1..<points.count {
            let from = points[index - 1]
            let to = points[index]
            let segmentKey = canonicalEdgeKey(routeNodeIds[index - 1], routeNodeIds[index])
            let control = controlPoint(
                from: from,
                to: to,
                seed: stableSeed(for: segmentKey),
                curvature: 0.07
            )
            routePath.addQuadCurve(to: to, control: control)
        }

        let trimmed = routePath.trimmedPath(from: 0, to: routeDrawProgress)
        context.stroke(
            trimmed,
            with: .color(.orange),
            style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round)
        )
    }

    private func animateRouteIfNeeded() {
        guard !routeNodeIds.isEmpty else {
            routeDrawProgress = 0
            return
        }

        if reduceMotion {
            routeDrawProgress = 1
            return
        }

        routeDrawProgress = 0
        withAnimation(.easeOut(duration: 0.55)) {
            routeDrawProgress = 1
        }
    }

    private func accessibilityLabel(for node: Node) -> String {
        if node.id == startId {
            return "Start: \(node.name)"
        }
        if node.id == destinationId {
            return "Destination: \(node.name)"
        }

        let target: String
        if startId == nil {
            target = "start"
        } else if destinationId == nil {
            target = "destination"
        } else {
            target = (activeSelector == .start) ? "start" : "destination"
        }

        return "Set \(target) to \(node.name)"
    }

    private func loadOverlayImage() -> UIImage? {
        let candidateNames = [
            "\(graph.campusId)_overlay",
            graph.campusId
        ]

        for bundle in candidateBundles() {
            for name in candidateNames {
                if let image = UIImage(named: name, in: bundle, compatibleWith: nil) {
                    return image
                }
            }
        }

        return nil
    }

    private func candidateBundles() -> [Bundle] {
        var bundles = [Bundle.main]
        bundles.append(contentsOf: Bundle.allFrameworks)
        bundles.append(contentsOf: Bundle.allBundles)

        var seen = Set<URL>()
        return bundles.filter { bundle in
            let url = bundle.bundleURL.standardizedFileURL
            return seen.insert(url).inserted
        }
    }

    private func edgePath(for edge: Edge, rect: CGRect, nodeById: [String: Node]) -> Path? {
        guard
            let fromNode = nodeById[edge.from],
            let toNode = nodeById[edge.to]
        else {
            return nil
        }

        let from = CanvasGeometry.point(for: fromNode, in: rect)
        let to = CanvasGeometry.point(for: toNode, in: rect)

        var path = Path()
        path.move(to: from)
        let control = controlPoint(
            from: from,
            to: to,
            seed: stableSeed(for: canonicalEdgeKey(edge.from, edge.to)),
            curvature: 0.08
        )
        path.addQuadCurve(to: to, control: control)
        return path
    }

    private func canonicalEdgeKey(_ a: String, _ b: String) -> String {
        a < b ? "\(a)|\(b)" : "\(b)|\(a)"
    }

    private func stableSeed(for text: String) -> Int {
        text.utf8.reduce(17) { (($0 &* 31) &+ Int($1)) & 0x7fffffff }
    }

    private func controlPoint(
        from: CGPoint,
        to: CGPoint,
        seed: Int,
        curvature: CGFloat
    ) -> CGPoint {
        let dx = to.x - from.x
        let dy = to.y - from.y
        let length = max(hypot(dx, dy), 1)
        let normal = CGPoint(x: -dy / length, y: dx / length)
        let sign: CGFloat = (seed % 2 == 0) ? 1 : -1
        let offset = min(22, max(5, length * curvature))
        let mid = CGPoint(x: (from.x + to.x) * 0.5, y: (from.y + to.y) * 0.5)
        return CGPoint(
            x: mid.x + (normal.x * offset * sign),
            y: mid.y + (normal.y * offset * sign)
        )
    }
}
