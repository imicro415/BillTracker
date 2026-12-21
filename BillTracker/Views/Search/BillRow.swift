import SwiftUI

/// One search result: identifier, truncated title, latest action, last updated.
struct BillRow: View {
    let bill: Bill

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(bill.identifier)
                .font(.headline)
            Text(bill.title)
                .font(.subheadline)
                .lineLimit(2)
            if let action = bill.latestActionDescription, !action.isEmpty {
                Text(action)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Text(bill.updatedAt.relativeLabel)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    List(PreviewData.bills.prefix(3)) { bill in
        BillRow(bill: bill)
    }
}
