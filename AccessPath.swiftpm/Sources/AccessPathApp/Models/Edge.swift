import Foundation

struct Edge: Codable, Hashable {
    let from: String
    let to: String
    let distanceM: Double
    let stairsCount: Int
    let coveredRatio: Double
    let effort: Int

    enum CodingKeys: String, CodingKey {
        case from
        case to
        case distanceM = "distance_m"
        case stairsCount = "stairs_count"
        case coveredRatio = "covered_ratio"
        case effort
    }
}
