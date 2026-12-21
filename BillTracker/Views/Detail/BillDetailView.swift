import SwiftUI

// Placeholder so Search rows have somewhere to go. Replaced by the real detail screen next.
struct BillDetailView: View {
    let billId: String

    var body: some View {
        Text(billId)
            .navigationTitle("Bill")
    }
}
