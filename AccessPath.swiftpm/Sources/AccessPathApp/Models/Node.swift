import Foundation

enum NodeKind: String, Codable {
    case poi
    case junction
}

struct Node: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let kind: NodeKind
    let x: Double
    let y: Double

    var isPOI: Bool {
        kind == .poi
    }
}
