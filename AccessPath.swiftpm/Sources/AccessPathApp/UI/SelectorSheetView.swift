import SwiftUI

struct SelectorSheetView: View {
    let title: String
    let options: [Node]
    let onSelect: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""

    private var filtered: [Node] {
        if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return options
        }
        return options.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        NavigationStack {
            List(filtered) { node in
                Button(node.name) {
                    onSelect(node.id)
                    dismiss()
                }
            }
            .navigationTitle(title)
            .searchable(text: $searchText)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}
