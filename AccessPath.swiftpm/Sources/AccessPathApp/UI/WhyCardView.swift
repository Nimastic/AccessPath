import SwiftUI

struct WhyCardView: View {
    let data: WhyCardData?
    let message: String?

    var body: some View {
        Group {
            if let data {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Why this route")
                        .font(.headline)

                    Text(data.explanation)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    HStack {
                        metric("Distance", "\(Int(data.totalDistanceM.rounded())) m")
                        metric("Stairs", "\(data.stairsTotal)")
                    }
                    HStack {
                        metric("Covered", "\(Int(data.coveredPercent.rounded()))%")
                        metric("Effort", data.effortLabel)
                    }

                    if data.deltaVsShortestM > 0 {
                        Text("+\(Int(data.deltaVsShortestM.rounded())) m vs shortest")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("Matches shortest distance")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(12)
                .background(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.9),
                            Color(red: 0.95, green: 0.98, blue: 0.90).opacity(0.8)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: RoundedRectangle(cornerRadius: 12)
                )
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(data.accessibilitySummary)
            } else {
                Text(message ?? "Select start and destination to preview route details.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func metric(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.body.weight(.semibold))
        }
        .padding(8)
        .background(Color.white.opacity(0.45), in: RoundedRectangle(cornerRadius: 10))
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
