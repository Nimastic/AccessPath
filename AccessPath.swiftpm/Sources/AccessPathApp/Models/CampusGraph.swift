import Foundation

struct BoundsHint: Codable, Hashable {
    let minX: Double
    let minY: Double
    let maxX: Double
    let maxY: Double
}

struct CampusGraph: Codable, Hashable {
    let campusId: String
    let campusName: String
    let boundsHint: BoundsHint
    let nodes: [Node]
    let edges: [Edge]

    var poiNodes: [Node] {
        nodes.filter(\.isPOI).sorted { $0.name < $1.name }
    }

    var nodeById: [String: Node] {
        Dictionary(uniqueKeysWithValues: nodes.map { ($0.id, $0) })
    }
}
