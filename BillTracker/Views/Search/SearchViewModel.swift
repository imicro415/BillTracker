import Foundation
import Observation

/// Holds everything the Search screen shows. @Observable lets SwiftUI re-render
/// only the views that read a property when that property changes.
@Observable
final class SearchViewModel {
    enum Phase {
        case idle // nothing searched yet
        case loading
        case loaded
        case failed(String)
    }

    var jurisdictions: [Jurisdiction] = []
    var jurisdictionError: String?
    /// The selected state's OCD ID. The API accepts an ID or a name for `jurisdiction`.
    var selectedJurisdictionID: String?
    var query = ""

    private(set) var results: [Bill] = []
    private(set) var phase: Phase = .idle
    private(set) var isLoadingMore = false

    private var page = 1
    private var maxPage = 1
    /// The keyword of the search on screen. Later pages must use this, not `query`,
    /// which changes as the user types before pressing Search.
    private var activeQuery = ""
    private var searchTask: Task<Void, Never>?
    private let client = OpenStatesClient()

    var hasMorePages: Bool {
        page < maxPage
    }

    /// Where the state list is saved after the first fetch. The Caches folder is meant
    /// for data the app can re-download; if iOS clears it, the next launch fetches again.
    private let jurisdictionsCacheURL = URL.cachesDirectory.appending(path: "jurisdictions.json")

    /// Uses the saved list when there is one, so the picker works offline and
    /// launches don't spend API requests on data that almost never changes.
    func loadJurisdictions() async {
        guard jurisdictions.isEmpty else { return }

        if let data = try? Data(contentsOf: jurisdictionsCacheURL),
           let cached = try? JSONDecoder().decode([Jurisdiction].self, from: data),
           !cached.isEmpty
        {
            jurisdictions = cached
            return
        }

        do {
            jurisdictions = try await client.jurisdictions()
            jurisdictionError = nil
            // Saving is best-effort: if it fails, the next launch just fetches again.
            if let data = try? JSONEncoder().encode(jurisdictions) {
                try? data.write(to: jurisdictionsCacheURL)
            }
        } catch {
            jurisdictionError = error.localizedDescription
        }
    }

    /// Starts a new search from page 1. Any search still running is cancelled,
    /// so a slow old response can't overwrite newer results.
    func search() {
        guard let jurisdiction = selectedJurisdictionID else { return }
        searchTask?.cancel()
        phase = .loading
        results = []
        let query = query.trimmingCharacters(in: .whitespaces)
        activeQuery = query

        searchTask = Task {
            do {
                let response = try await client.searchBills(jurisdiction: jurisdiction, query: query, page: 1)
                results = response.results
                page = response.pagination.page
                maxPage = response.pagination.maxPage
                phase = .loaded
            } catch is CancellationError {
                // A newer search replaced this one.
            } catch let error as URLError where error.code == .cancelled {
                // URLSession reports cancellation as a URLError.
            } catch {
                phase = .failed(error.localizedDescription)
            }
        }
    }

    /// Called when the last row appears on screen.
    func loadNextPage() async {
        guard let jurisdiction = selectedJurisdictionID, hasMorePages, !isLoadingMore else { return }
        isLoadingMore = true
        defer { isLoadingMore = false }
        do {
            let response = try await client.searchBills(
                jurisdiction: jurisdiction,
                query: activeQuery,
                page: page + 1
            )
            results += response.results
            page = response.pagination.page
            maxPage = response.pagination.maxPage
        } catch {
            // Leave the results already shown in place. Scrolling to the bottom again retries.
        }
    }

    /// For previews: show results without a network call.
    func showPreviewResults(_ bills: [Bill]) {
        results = bills
        phase = .loaded
    }

    /// For Resetting the Search Window
    func reset() {
        searchTask?.cancel() // first, to cancel out any search currently still happening
        searchTask = nil
        selectedJurisdictionID = nil
        query = ""
        results = []
        page = 1; maxPage = 1; activeQuery = ""
        phase = .idle
    }
}
