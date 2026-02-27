import Foundation

struct WhyCardData {
    let explanation: String
    let totalDistanceM: Double
    let stairsTotal: Int
    let coveredPercent: Double
    let effortLabel: String
    let deltaVsShortestM: Double

    var accessibilitySummary: String {
        let deltaText: String
        if deltaVsShortestM > 0 {
            deltaText = "This route is \(Int(deltaVsShortestM.rounded())) meters longer than shortest."
        } else {
            deltaText = "This route matches the shortest distance."
        }

        return "\(explanation). Distance \(Int(totalDistanceM.rounded())) meters. Stairs \(stairsTotal). Covered \(Int(coveredPercent.rounded())) percent. Effort \(effortLabel). \(deltaText)"
    }
}

enum RouteMetrics {
    static func buildWhyCard(
        route: RouteResult,
        mode: RouteMode,
        shortestDistance: Double
    ) -> WhyCardData {
        let totalDistance = route.edges.reduce(0) { $0 + $1.distanceM }
        let stairs = route.edges.reduce(0) { $0 + $1.stairsCount }

        let weightedCovered = route.edges.reduce(0.0) { partial, edge in
            partial + edge.distanceM * edge.coveredRatio
        }
        let weightedEffort = route.edges.reduce(0.0) { partial, edge in
            partial + edge.distanceM * Double(edge.effort)
        }

        let coveredPct = totalDistance > 0 ? (weightedCovered / totalDistance) * 100.0 : 0.0
        let effortAvg = totalDistance > 0 ? (weightedEffort / totalDistance) : 0.0
        let effortLabel = effortLabel(for: effortAvg)

        let explanation = explanationText(mode: mode, stairs: stairs, coveredPct: coveredPct, effortLabel: effortLabel)

        return WhyCardData(
            explanation: explanation,
            totalDistanceM: totalDistance,
            stairsTotal: stairs,
            coveredPercent: coveredPct,
            effortLabel: effortLabel,
            deltaVsShortestM: max(0, totalDistance - shortestDistance)
        )
    }

    private static func explanationText(mode: RouteMode, stairs: Int, coveredPct: Double, effortLabel: String) -> String {
        if mode.stepFree {
            return "Step-free route selected to avoid all stairs."
        }
        if mode.avoidStairs {
            return "Route reduces stairs where possible while keeping distance reasonable."
        }
        if mode.covered {
            return "Route prioritizes sheltered walkways for better weather comfort."
        }
        if mode.lowEffort {
            return "Route favors gentler links to lower walking effort."
        }
        if stairs == 0 {
            return "This is the shortest route and it is already stair-free."
        }
        return "This is the shortest available route with balanced trade-offs."
    }

    private static func effortLabel(for effortAvg: Double) -> String {
        if effortAvg <= 1.0 {
            return "Low"
        }
        if effortAvg <= 2.0 {
            return "Medium"
        }
        return "High"
    }
}
