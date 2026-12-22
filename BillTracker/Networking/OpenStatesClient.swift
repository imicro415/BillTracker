import Foundation

enum OpenStatesError: LocalizedError {
    case missingAPIKey
    case invalidResponse // response wasn't HTTP
    case invalidURL
    case badAPIKey // 403
    case rateLimited // 429
    case server(statusCode: Int) // any other non-2xx

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "API Key is missing"
        case .invalidResponse:
            return "The server sent an unexpected response"
        case .invalidURL:
            return "Invalid URL"
        case .badAPIKey:
            return "API key is invalid"
        case .rateLimited:
            return "Too many requests. Wait a minute and retry."
        case let .server(statusCode):
            return "Error Code: \(statusCode)"
        }
    }
}

struct OpenStatesClient {
    private let baseURL = URL(string: "https://v3.openstates.org")!

    /// Generic get func that can handle the requests of the 3 public functions
    private func get<T: Decodable>(_ path: String, queryItems: [URLQueryItem]) async throws -> T {
        // Ensure API key is entered
        guard let key = APIKey.openStates, !key.isEmpty
        else { throw OpenStatesError.missingAPIKey }

        // Pipe in path and create endpoint
        let endpoint = baseURL.appending(path: path)

        // Form the final URL
        guard var components = URLComponents(url: endpoint, resolvingAgainstBaseURL: false)
        else { throw OpenStatesError.invalidURL }
        components.queryItems = queryItems
        guard let url = components.url
        else { throw OpenStatesError.invalidURL }

        // Create the request
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(key, forHTTPHeaderField: "X-API-KEY")

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let http = response as? HTTPURLResponse else { throw OpenStatesError.invalidResponse }

        switch http.statusCode {
        case 200 ... 299:
            break
        case 403:
            throw OpenStatesError.badAPIKey
        case 429:
            throw OpenStatesError.rateLimited
        default:
            throw OpenStatesError.server(statusCode: http.statusCode)
        }

        return try JSONDecoder.openStates.decode(T.self, from: data)
    }

    func bill(id: String) async throws -> Bill {
        let items = [
            URLQueryItem(name: "include", value: "actions"),
            URLQueryItem(name: "include", value: "sponsorships"),
            URLQueryItem(name: "include", value: "abstracts")
        ]
        return try await get("/bills/" + id, queryItems: items)
    }

    func jurisdictions() async throws -> [Jurisdiction] {
        var all: [Jurisdiction] = []
        var page = 1
        var maxPage = 1
        /* loops because API caps per_page at 52
         but there are 56 states, DC, and territories
         so it takes 2 pages */
        repeat {
            let items = [
                URLQueryItem(name: "classification", value: "state"),
                URLQueryItem(name: "per_page", value: "52"),
                URLQueryItem(name: "page", value: String(page))
            ]
            let response: Page<Jurisdiction> = try await get("/jurisdictions", queryItems: items)

            all.append(contentsOf: response.results)
            maxPage = response.pagination.maxPage

            page += 1
        } while page <= maxPage

        return all
    }

    func searchBills(jurisdiction: String, query: String, page: Int) async throws -> Page<Bill> {
        var items = [
            URLQueryItem(name: "jurisdiction", value: jurisdiction),
            URLQueryItem(name: "sort", value: "updated_desc"),
            URLQueryItem(name: "include", value: "actions"),
            URLQueryItem(name: "include", value: "sponsorships"),
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "per_page", value: "20") // max value is 20 in API, 21 returns a 400
        ]
        // Added only upon user input, as just a jurisdiction is a valid search
        if !query.isEmpty {
            items.append(URLQueryItem(name: "q", value: query))
        }

        return try await get("/bills", queryItems: items)
    }
}
