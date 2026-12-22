import SwiftData
import SwiftUI

/// Pushed from Search or Watchlist. Takes only the ID so both screens can open it,
/// then fetches the full bill (with actions and sponsors) itself.
struct BillDetailView: View {
    let billId: String

    @Environment(\.modelContext) private var modelContext
    /// The saved WatchedBill for this bill, if any. Empty when the bill isn't watched.
    @Query private var watchedMatches: [WatchedBill]

    @State private var bill: Bill?
    @State private var errorMessage: String?

    private let client = OpenStatesClient()

    init(billId: String) {
        self.billId = billId
        _watchedMatches = Query(filter: #Predicate<WatchedBill> { $0.billId == billId })
    }

    private var watched: WatchedBill? {
        watchedMatches.first
    }

    var body: some View {
        Group {
            if let bill {
                content(for: bill)
            } else if let errorMessage {
                ContentUnavailableView {
                    Label("Couldn't Load Bill", systemImage: "wifi.exclamationmark")
                } description: {
                    Text(errorMessage)
                } actions: {
                    Button("Try Again") {
                        Task { await load() }
                    }
                }
            } else {
                ProgressView("Loading…")
            }
        }
        .navigationTitle(bill?.identifier ?? "Bill")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let bill {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        toggleWatch(bill)
                    } label: {
                        Label(
                            watched == nil ? "Watch" : "Unwatch",
                            systemImage: watched == nil ? "bookmark" : "bookmark.fill"
                        )
                    }
                }
            }
        }
        .task {
            await load()
        }
    }

    private func content(for bill: Bill) -> some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text(bill.identifier)
                        .font(.title2.bold())
                    Text(bill.title)
                        .font(.body)
                    Text("\(bill.jurisdiction.name) · \(bill.session) session")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(bill.updatedAt.relativeLabel)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
            if let summary = bill.summary {
                Section("Summary") {
                    Text(summary)
                }
            }
            Section("Sponsors") {
                let sponsors = bill.sponsorships ?? []
                if sponsors.isEmpty {
                    Text("No sponsors listed")
                        .foregroundStyle(.secondary)
                }
                ForEach(sponsors) { sponsor in
                    SponsorRow(sponsor: sponsor)
                }
            }

            Section("Action History") {
                // Newest first, so the latest status is at the top.
                let actions = (bill.actions ?? []).sorted { $0.order > $1.order }
                if actions.isEmpty {
                    Text("No actions recorded")
                        .foregroundStyle(.secondary)
                }
                ForEach(actions) { action in
                    ActionRow(action: action)
                }
            }
        }
    }

    private func load() async {
        errorMessage = nil
        do {
            let fetched = try await client.bill(id: billId)
            bill = fetched
            markSeen(fetched)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Viewing a watched bill records its current updated_at, which clears the "Updated" badge.
    private func markSeen(_ bill: Bill) {
        watched?.lastSeenUpdatedAt = bill.updatedAt
    }

    private func toggleWatch(_ bill: Bill) {
        if let watched {
            modelContext.delete(watched)
        } else {
            modelContext.insert(WatchedBill(
                billId: bill.id,
                identifier: bill.identifier,
                title: bill.title,
                jurisdictionName: bill.jurisdiction.name,
                lastSeenUpdatedAt: bill.updatedAt
            ))
        }
    }
}

private struct SponsorRow: View {
    let sponsor: Sponsorship

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(sponsor.person?.name ?? sponsor.name)
                // Committees and unmatched sponsors have no person, so no party.
                if let party = sponsor.person?.party {
                    Text(party)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Text(sponsor.primary ? "Primary" : "Cosponsor")
                .font(.caption)
                .foregroundStyle(sponsor.primary ? .primary : .secondary)
        }
    }
}

private struct ActionRow: View {
    let action: BillAction

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(action.day?.formatted(date: .abbreviated, time: .omitted) ?? action.date)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(action.description)
        }
    }
}

#Preview {
    NavigationStack {
        BillDetailView(billId: PreviewData.bill?.id ?? "")
    }
    .modelContainer(for: WatchedBill.self, inMemory: true)
}
