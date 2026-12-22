import Foundation

// Types for the Open States v3 responses. Only the fields the app uses are declared;
// JSONDecoder ignores the rest. Decode them with JSONDecoder.openStates, which maps
// snake_case keys (updated_at) to camelCase properties (updatedAt).

/// The wrapper around list endpoints. Generic so /bills and /jurisdictions can share it.
struct Page<Item: Decodable>: Decodable {
    let results: [Item]
    let pagination: Pagination
}

struct Pagination: Decodable {
    let perPage: Int
    let page: Int
    let maxPage: Int
    let totalItems: Int
}

/// Codable rather than just Decodable so the list can be cached to disk.
struct Jurisdiction: Codable, Identifiable, Hashable {
    let id: String
    let name: String
}

struct Bill: Decodable, Identifiable, Hashable {
    let id: String
    let identifier: String
    let title: String
    let session: String
    let jurisdiction: Jurisdiction
    let updatedAt: Date
    // The API sends "" when a bill has no actions, so this stays a String and is parsed below.
    let latestActionDate: String?
    let latestActionDescription: String?
    // Only present when the request asks for them with `include`.
    let actions: [BillAction]?
    let sponsorships: [Sponsorship]?
    let abstracts: [BillAbstract]?

    var latestActionDay: Date? {
        latestActionDate.flatMap(OpenStatesDate.parse)
    }

    var summary: String? {
        guard let text = abstracts?.first?.abstract, !text.isEmpty else { return nil }
        return text
    }
}

struct BillAction: Decodable, Identifiable, Hashable {
    let id: String
    let description: String
    let date: String
    let order: Int

    var day: Date? {
        OpenStatesDate.parse(date)
    }
}

struct Sponsorship: Decodable, Identifiable, Hashable {
    let id: String
    let name: String
    let primary: Bool
    /// Missing when the sponsor is a committee or wasn't matched to a legislator.
    let person: Person?

    struct Person: Decodable, Hashable {
        let name: String
        let party: String
    }
}

struct BillAbstract: Decodable, Hashable {
    let abstract: String
}
