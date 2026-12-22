import SwiftData
import SwiftUI

struct WatchlistView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WatchedBill.addedAt, order: .reverse) private var watchedBills: [WatchedBill]

    /// The newest updated_at fetched for each bill this session, keyed by bill ID.
    /// Not saved: it's re-fetched, and only lastSeenUpdatedAt needs to survive a restart.
    @State private var latestUpdates: [String: Date] = [:]
    @State private var lastRefresh: Date?
    @State private var isRefreshing = false
    @State private var refreshError: String?

    private let client = OpenStatesClient()

    var body: some View {
        List {
            Section {
                ForEach(watchedBills) { bill in
                    NavigationLink(value: bill.billId) {
                        WatchedBillRow(bill: bill, isUpdated: isUpdated(bill))
                    }
                }
                .onDelete(perform: unwatch)
            } footer: {
                if let refreshError {
                    Text(refreshError)
                }
            }
        }
        .overlay {
            if watchedBills.isEmpty {
                ContentUnavailableView(
                    "No Watched Bills",
                    systemImage: "bookmark",
                    description: Text("Tap the bookmark on a bill to watch it. Updated bills are flagged here.")
                )
            }
        }
        .navigationTitle("Watchlist")
        .navigationDestination(for: String.self) { billId in
            BillDetailView(billId: billId)
        }
        .toolbar {
            if isRefreshing {
                ToolbarItem(placement: .topBarTrailing) {
                    ProgressView()
                }
            }
        }
        .refreshable {
            await refresh()
        }
        .task {
            // Re-check on appear, but at most every 5 minutes so switching tabs
            // doesn't spend the free tier's rate limit.
            if let lastRefresh, Date.now.timeIntervalSince(lastRefresh) < 5 * 60 { return }
            await refresh()
        }
    }

    private func isUpdated(_ bill: WatchedBill) -> Bool {
        guard let latest = latestUpdates[bill.billId] else { return false }
        return latest > bill.lastSeenUpdatedAt
    }

    /// Fetches each watched bill one at a time and records its current updated_at.
    private func refresh() async {
        guard !watchedBills.isEmpty, !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }
        refreshError = nil

        for watched in watchedBills {
            do {
                let bill = try await client.bill(id: watched.billId)
                latestUpdates[watched.billId] = bill.updatedAt
            } catch OpenStatesError.rateLimited {
                refreshError = OpenStatesError.rateLimited.localizedDescription
                break // every remaining request would be refused too
            } catch {
                // One failed bill (e.g. removed from Open States) shouldn't stop the others.
                refreshError = "Couldn't check some bills: \(error.localizedDescription)"
            }
        }
        lastRefresh = .now
    }

    private func unwatch(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(watchedBills[index])
        }
    }
}

private struct WatchedBillRow: View {
    let bill: WatchedBill
    let isUpdated: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                Text(bill.identifier)
                    .font(.headline)
                Text(bill.title)
                    .font(.subheadline)
                    .lineLimit(2)
                Text(bill.jurisdictionName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if isUpdated {
                Text("Updated")
                    .font(.caption.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(.tint, in: Capsule())
                    .foregroundStyle(.white)
            }
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    NavigationStack {
        WatchlistView()
    }
    .modelContainer(for: WatchedBill.self, inMemory: true)
}
