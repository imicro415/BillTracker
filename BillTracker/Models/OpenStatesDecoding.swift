import Foundation

/// Open States mixes full timestamps ("2026-12-05T10:43:23.221947+00:00")
/// with plain days ("2026-05-18").
nonisolated enum OpenStatesDate {
    static func parse(_ string: String) -> Date? {
        let withFraction = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
        if let date = try? withFraction.parse(string) {
            return date
        }
        if let date = try? Date.ISO8601FormatStyle().parse(string) {
            return date
        }
        // A plain day has no time zone. Reading it as local midnight keeps it on the same
        // day when displayed; reading it as UTC would show May 17 for May 18 in New York.
        let dayOnly = Date.ISO8601FormatStyle(timeZone: .current).year().month().day()
        return try? dayOnly.parse(string)
    }
}

extension JSONDecoder {
    static var openStates: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        // The built-in .iso8601 strategy isn't guaranteed to accept fractional seconds.
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let string = try container.decode(String.self)
            guard let date = OpenStatesDate.parse(string) else {
                throw DecodingError.dataCorruptedError(
                    in: container,
                    debugDescription: "Unrecognized date: \(string)"
                )
            }
            return date
        }
        return decoder
    }
}
