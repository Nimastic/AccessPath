import SwiftUI

struct AttributionFooterView: View {
    var body: some View {
        Text("POI names referenced from NUS campus maps.")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 4)
    }
}
