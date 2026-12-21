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
    private var searchTask: Task<Void, Never>?
    private let client = OpenStatesClient()

    var canSearch: Bool {
        selectedJurisdictionID != nil
    }

    var hasMorePages: Bool {
        page < maxPage
    }

    func loadJurisdictions() async {
        guard jurisdictions.isEmpty else { return }
        do {
            jurisdictions = try await client.jurisdictions()
            jurisdictionError = nil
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
                query: query.trimmingCharacters(in: .whitespaces),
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
}
