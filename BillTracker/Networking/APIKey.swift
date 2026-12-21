import Foundation

enum APIKey {
    /// Secrets.xcconfig -> build setting -> Info.plist -> here.
    static var openStates: String? {
        Bundle.main.object(forInfoDictionaryKey: "OpenStatesAPIKey") as? String
    }
}
