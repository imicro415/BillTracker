import Foundation

/// Decodes the saved API responses in Fixtures/ so previews never hit the network.
enum PreviewData {
    static var bills: [Bill] {
        guard let page = try? JSONDecoder.openStates.decode(Page<Bill>.self, from: load("bills")) else {
            return []
        }
        return page.results
    }

    static var bill: Bill? {
        try? JSONDecoder.openStates.decode(Bill.self, from: load("bill"))
    }

    private static func load(_ name: String) -> Data {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json"),
              let data = try? Data(contentsOf: url)
        else {
            return Data()
        }
        return data
    }
}
