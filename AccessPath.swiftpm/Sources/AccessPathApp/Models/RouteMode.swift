import Foundation

struct RouteMode: Equatable {
    var stepFree: Bool = false
    var avoidStairs: Bool = false
    var covered: Bool = false
    var lowEffort: Bool = false

    static let shortest = RouteMode()

    var isShortestMode: Bool {
        self == .shortest
    }

    func allows(edge: Edge) -> Bool {
        if stepFree && edge.stairsCount > 0 {
            return false
        }
        return true
    }

    func effectiveCost(for edge: Edge) -> Double {
        var cost = edge.distanceM

        if avoidStairs {
            cost += Double(edge.stairsCount) * 250.0
        }
        if covered {
            cost += (1.0 - edge.coveredRatio) * edge.distanceM * 1.2
        }
        if lowEffort {
            cost += Double(edge.effort) * 120.0
        }

        return cost
    }
}
