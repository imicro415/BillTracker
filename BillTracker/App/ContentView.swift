import SwiftData
import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            Tab("Search", systemImage: "magnifyingglass") {
                NavigationStack {
                    SearchView()
                }
            }
            Tab("Watchlist", systemImage: "bookmark") {
                NavigationStack {
                    WatchlistView()
                }
            }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: WatchedBill.self, inMemory: true)
}
