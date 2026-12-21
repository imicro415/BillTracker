import SwiftUI

struct SearchView: View {
    var body: some View {
        ContentUnavailableView(
            "Search Bills",
            systemImage: "magnifyingglass",
            description: Text("Pick a state and enter a keyword to find legislation.")
        )
        .navigationTitle("Search")
    }
}

#Preview {
    NavigationStack {
        SearchView()
    }
}
