import Foundation

struct Router {
    private struct Adjacency {
        let nextNodeId: String
        let edge: Edge
    }

    private struct State: Comparable {
        let nodeId: String
        let cost: Double

        static func < (lhs: State, rhs: State) -> Bool {
            lhs.cost < rhs.cost
        }
    }

    private let graph: CampusGraph
    private let adjacency: [String: [Adjacency]]

    init(graph: CampusGraph) {
        self.graph = graph
        self.adjacency = Router.makeAdjacency(from: graph.edges)
    }

    func route(from start: String, to destination: String, mode: RouteMode) -> RouteResult? {
        guard start != destination else {
            return RouteResult(nodePath: [start], edges: [], effectiveCost: 0)
        }

        guard graph.nodeById[start] != nil, graph.nodeById[destination] != nil else {
            return nil
        }

        var queue: [State] = [State(nodeId: start, cost: 0)]
        var bestCost: [String: Double] = [start: 0]
        var previous: [String: (nodeId: String, edge: Edge)] = [:]

        while !queue.isEmpty {
            queue.sort(by: <)
            let current = queue.removeFirst()

            if current.nodeId == destination {
                break
            }

            guard current.cost <= (bestCost[current.nodeId] ?? .greatestFiniteMagnitude) else {
                continue
            }

            for next in adjacency[current.nodeId, default: []] {
                if !mode.allows(edge: next.edge) {
                    continue
                }

                let nextCost = current.cost + mode.effectiveCost(for: next.edge)
                if nextCost < (bestCost[next.nextNodeId] ?? .greatestFiniteMagnitude) {
                    bestCost[next.nextNodeId] = nextCost
                    previous[next.nextNodeId] = (current.nodeId, next.edge)
                    queue.append(State(nodeId: next.nextNodeId, cost: nextCost))
                }
            }
        }

        guard let destinationCost = bestCost[destination] else {
            return nil
        }

        var nodePath: [String] = []
        var edgePath: [Edge] = []
        var cursor = destination
        nodePath.append(cursor)

        while cursor != start {
            guard let prev = previous[cursor] else {
                return nil
            }
            edgePath.append(prev.edge)
            cursor = prev.nodeId
            nodePath.append(cursor)
        }

        return RouteResult(
            nodePath: nodePath.reversed(),
            edges: edgePath.reversed(),
            effectiveCost: destinationCost
        )
    }

    private static func makeAdjacency(from edges: [Edge]) -> [String: [Adjacency]] {
        var map: [String: [Adjacency]] = [:]

        for edge in edges {
            map[edge.from, default: []].append(Adjacency(nextNodeId: edge.to, edge: edge))
            map[edge.to, default: []].append(Adjacency(nextNodeId: edge.from, edge: edge))
        }

        return map
    }
}
