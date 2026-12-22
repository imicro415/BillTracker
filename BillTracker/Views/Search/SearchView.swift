import SwiftUI

struct SearchView: View {
    @State private var viewModel = SearchViewModel()

    var body: some View {
        List {
            Section {
                Picker("State", selection: $viewModel.selectedJurisdictionID) {
                    Text("Choose a State").tag(String?.none)
                    ForEach(viewModel.jurisdictions) { jurisdiction in
                        Text(jurisdiction.name).tag(Optional(jurisdiction.id))
                    }
                }
                if let error = viewModel.jurisdictionError {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.secondary)
                    Button("Retry Loading States") {
                        Task { await viewModel.loadJurisdictions() }
                    }
                }
            }

            if case .loaded = viewModel.phase {
                Section {
                    ForEach(viewModel.results) { bill in
                        NavigationLink(value: bill) {
                            BillRow(bill: bill)
                        }
                        .onAppear {
                            if bill.id == viewModel.results.last?.id {
                                Task { await viewModel.loadNextPage() }
                            }
                        }
                    }
                    if viewModel.isLoadingMore {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .overlay {
            stateOverlay
        }
        .navigationTitle("Search")
        .navigationDestination(for: Bill.self) { bill in
            BillDetailView(billId: bill.id)
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Reset") { viewModel.reset() }
                    .disabled(viewModel.selectedJurisdictionID == nil && viewModel.query.isEmpty)
            }
        }
        .searchable(
            text: $viewModel.query,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: "Keyword, e.g. education"
        )
        .onSubmit(of: .search) {
            viewModel.search()
        }
        .onChange(of: viewModel.selectedJurisdictionID) {
            viewModel.search()
        }
        .task {
            await viewModel.loadJurisdictions()
        }
    }

    /// Loading, empty and error states, drawn over the list's empty area.
    @ViewBuilder
    private var stateOverlay: some View {
        switch viewModel.phase {
        case .idle:
            ContentUnavailableView(
                "Search Bills",
                systemImage: "magnifyingglass",
                description: Text("Choose a state, then search by keyword.")
            )
        case .loading:
            ProgressView("Searching…")
        case .loaded where viewModel.results.isEmpty:
            ContentUnavailableView.search(text: viewModel.query)
        case .loaded:
            EmptyView()
        case let .failed(message):
            ContentUnavailableView {
                Label("Search Failed", systemImage: "wifi.exclamationmark")
            } description: {
                Text(message)
            } actions: {
                Button("Try Again") {
                    viewModel.search()
                }
            }
        }
    }
}

#Preview("Results") {
    let viewModel = SearchViewModel()
    viewModel.showPreviewResults(PreviewData.bills)
    return NavigationStack {
        SearchView(viewModel: viewModel)
    }
}

#Preview("Empty") {
    NavigationStack {
        SearchView()
    }
}

extension SearchView {
    /// Lets previews inject a view model that already has data.
    init(viewModel: SearchViewModel) {
        _viewModel = State(initialValue: viewModel)
    }
}
