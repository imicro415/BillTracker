import SwiftData
import SwiftUI

@main
struct BillTrackerApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: WatchedBill.self)
    }
}
