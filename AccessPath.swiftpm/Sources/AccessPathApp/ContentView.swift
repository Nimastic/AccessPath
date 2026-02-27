import SwiftUI

enum CampusOption: String, CaseIterable, Identifiable {
    case kentRidge = "kent_ridge"
    case utown = "utown"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .kentRidge: return "Kent Ridge"
        case .utown: return "UTown"
        }
    }
}

enum ActiveSelector {
    case start
    case destination
}

struct ContentView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var selectedCampus: CampusOption = .kentRidge
    @State private var graph: CampusGraph?
    @State private var router: Router?
    @State private var mode: RouteMode = .shortest
    @State private var startId: String?
    @State private var destinationId: String?
    @State private var activeSelector: ActiveSelector = .start
    @State private var routeResult: RouteResult?
    @State private var whyCardData: WhyCardData?
    @State private var routeIssueMessage: String?
    @State private var loadError: String?
    @State private var showStartSheet = false
    @State private var showDestinationSheet = false
    @State private var shortestCache: [String: RouteResult] = [:]
    @State private var showCampusOverlay = true
    @State private var showLandmarkLabels = false
    @State private var overlayOpacity = 0.26

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.95, green: 0.98, blue: 1.0),
                        Color(red: 0.92, green: 0.95, blue: 0.99)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 12) {
                        campusPicker

                        if let graph {
                            MapCanvasView(
                                graph: graph,
                                routeNodeIds: routeResult?.nodePath ?? [],
                                startId: startId,
                                destinationId: destinationId,
                                activeSelector: activeSelector,
                                showCampusOverlay: showCampusOverlay,
                                showLandmarkLabels: showLandmarkLabels,
                                overlayOpacity: overlayOpacity,
                                reduceMotion: reduceMotion,
                                onPOITap: handleMapPOITap(_:))

                            mapDisplayPanel

                            selectorSection(graph: graph)

                            ModePanelView(mode: $mode) {
                                mode = .shortest
                                recomputeRoute()
                            }

                            WhyCardView(data: whyCardData, message: routeIssueMessage)
                            AttributionFooterView()
                        } else if let loadError {
                            Text(loadError)
                                .font(.body)
                                .foregroundStyle(.red)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        } else {
                            ProgressView("Loading campus graph...")
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("AccessPath")
        }
        .onAppear {
            loadCampus()
        }
        .onChange(of: selectedCampus) { _, _ in
            loadCampus()
        }
        .onChange(of: mode) { _, _ in
            recomputeRoute()
        }
        .sheet(isPresented: $showStartSheet) {
            if let graph {
                SelectorSheetView(title: "Choose Start", options: graph.poiNodes) { selected in
                    startId = selected
                    activeSelector = .destination
                    recomputeRoute()
                }
            }
        }
        .sheet(isPresented: $showDestinationSheet) {
            if let graph {
                SelectorSheetView(title: "Choose Destination", options: graph.poiNodes) { selected in
                    destinationId = selected
                    recomputeRoute()
                }
            }
        }
    }

    private var campusPicker: some View {
        Picker("Campus", selection: $selectedCampus) {
            ForEach(CampusOption.allCases) { campus in
                Text(campus.displayName).tag(campus)
            }
        }
        .pickerStyle(.segmented)
        .padding(10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private var mapDisplayPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Map Layers")
                .font(.headline)

            Toggle("Campus overlay", isOn: $showCampusOverlay)
            Toggle("Landmark labels", isOn: $showLandmarkLabels)

            if showCampusOverlay {
                HStack {
                    Text("Overlay strength")
                        .font(.subheadline)
                    Slider(value: $overlayOpacity, in: 0.1...0.45, step: 0.05)
                }
            }
        }
        .padding(12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func selectorSection(graph: CampusGraph) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Button {
                    activeSelector = .start
                } label: {
                    chip(title: "Start", isActive: activeSelector == .start)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Set active selector to start")

                Button {
                    activeSelector = .destination
                } label: {
                    chip(title: "End", isActive: activeSelector == .destination)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Set active selector to destination")
            }

            selectorRow(
                title: "Start",
                value: displayName(for: startId, graph: graph),
                action: { showStartSheet = true }
            )
            selectorRow(
                title: "Destination",
                value: displayName(for: destinationId, graph: graph),
                action: { showDestinationSheet = true }
            )
        }
    }

    private func selectorRow(title: String, value: String, action: @escaping () -> Void) -> some View {
        HStack {
            Text(title)
                .font(.subheadline.weight(.semibold))
            Text(value)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Button("Choose", action: action)
                .buttonStyle(.bordered)
        }
    }

    private func chip(title: String, isActive: Bool) -> some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(isActive ? Color.blue.opacity(0.2) : Color.gray.opacity(0.15), in: Capsule())
    }

    private func displayName(for id: String?, graph: CampusGraph) -> String {
        guard let id, let node = graph.nodeById[id] else {
            return "Not set"
        }
        return node.name
    }

    private func loadCampus() {
        do {
            let loaded = try GraphLoader.loadGraph(filename: selectedCampus.rawValue)
            graph = loaded
            router = Router(graph: loaded)
            loadError = nil
            mode = .shortest
            startId = nil
            destinationId = nil
            activeSelector = .start
            routeResult = nil
            whyCardData = nil
            routeIssueMessage = nil
            shortestCache = [:]
        } catch {
            graph = nil
            router = nil
            loadError = error.localizedDescription
            routeIssueMessage = nil
        }
    }

    private func handleMapPOITap(_ node: Node) {
        guard node.isPOI else { return }

        if startId == nil {
            startId = node.id
            activeSelector = .destination
        } else if destinationId == nil {
            destinationId = node.id
        } else {
            switch activeSelector {
            case .start:
                startId = node.id
            case .destination:
                destinationId = node.id
            }
        }

        recomputeRoute()
    }

    private func recomputeRoute() {
        guard
            let startId,
            let destinationId,
            let router
        else {
            routeResult = nil
            whyCardData = nil
            routeIssueMessage = nil
            return
        }

        guard let constrained = router.route(from: startId, to: destinationId, mode: mode) else {
            routeResult = nil
            whyCardData = nil
            routeIssueMessage = routeUnavailableMessage(for: mode)
            return
        }

        let shortest = shortestRoute(from: startId, to: destinationId, router: router)
        routeResult = constrained
        routeIssueMessage = nil
        whyCardData = RouteMetrics.buildWhyCard(
            route: constrained,
            mode: mode,
            shortestDistance: shortest?.edges.reduce(0) { $0 + $1.distanceM } ?? constrained.edges.reduce(0) { $0 + $1.distanceM }
        )
    }

    private func shortestRoute(from startId: String, to destinationId: String, router: Router) -> RouteResult? {
        let key = "\(selectedCampus.rawValue)|\(startId)|\(destinationId)"
        if let cached = shortestCache[key] {
            return cached
        }

        let result = router.route(from: startId, to: destinationId, mode: .shortest)
        if let result {
            shortestCache[key] = result
        }
        return result
    }

    private func routeUnavailableMessage(for mode: RouteMode) -> String {
        if mode.isShortestMode {
            return "No route found between these selected points."
        }
        if mode.stepFree {
            return "No step-free route is available for this pair. Try turning off Step-free or choosing another destination."
        }
        return "No route matches the current preferences. Try turning off one of the route preferences."
    }
}
