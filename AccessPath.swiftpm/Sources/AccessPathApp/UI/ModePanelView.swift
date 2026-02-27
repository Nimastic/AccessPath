import SwiftUI

struct ModePanelView: View {
    @Binding var mode: RouteMode
    let onShowShortest: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Route Preferences")
                .font(.headline)

            Toggle(isOn: $mode.stepFree) {
                Label("Wheelchair / Step-free", systemImage: "figure.roll")
            }
                .accessibilityLabel("Wheelchair step free mode")

            Toggle(isOn: $mode.avoidStairs) {
                Label("Avoid stairs", systemImage: "figure.stairs")
            }
                .accessibilityLabel("Avoid stairs")

            Toggle(isOn: $mode.covered) {
                Label("Covered", systemImage: "cloud.rain")
            }
                .accessibilityLabel("Prefer covered paths")

            Toggle(isOn: $mode.lowEffort) {
                Label("Low slope / effort", systemImage: "figure.walk")
            }
                .accessibilityLabel("Prefer low effort route")

            Button("Show Shortest", action: onShowShortest)
                .buttonStyle(.borderedProminent)
                .padding(.top, 4)
        }
        .padding(12)
        .background(
            LinearGradient(
                colors: [
                    Color.white.opacity(0.88),
                    Color(red: 0.90, green: 0.95, blue: 1.0).opacity(0.72)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 12)
        )
    }
}
