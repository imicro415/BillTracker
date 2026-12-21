import SwiftData
import SwiftUI

struct WatchlistView: View {
    @Query(sort: \WatchedBill.addedAt, order: .reverse) private var watchedBills: [WatchedBill]

    var body: some View {
        List(watchedBills) { bill in
            VStack(alignment: .leading) {
                Text(bill.identifier)
                    .font(.headline)
                Text(bill.title)
                    .lineLimit(2)
            }
        }
        .overlay {
            if watchedBills.isEmpty {
                ContentUnavailableView(
                    "No Watched Bills",
                    systemImage: "bookmark",
                    description: Text("Bills you watch will appear here.")
                )
            }
        }
        .navigationTitle("Watchlist")
    }
}

#Preview {
    NavigationStack {
        WatchlistView()
    }
    .modelContainer(for: WatchedBill.self, inMemory: true)
}
