import Foundation
import SwiftData

@Model
final class WatchedBill {
    /// Full Open States ID, e.g. "ocd-bill/<uuid>". Unique, so a bill can't be watched twice.
    @Attribute(.unique) var billId: String
    var identifier: String
    var title: String
    var jurisdictionName: String
    /// The bill's `updated_at` when the user last viewed it. A newer value from the API means "Updated".
    var lastSeenUpdatedAt: Date
    var addedAt: Date

    init(
        billId: String,
        identifier: String,
        title: String,
        jurisdictionName: String,
        lastSeenUpdatedAt: Date,
        addedAt: Date = .now
    ) {
        self.billId = billId
        self.identifier = identifier
        self.title = title
        self.jurisdictionName = jurisdictionName
        self.lastSeenUpdatedAt = lastSeenUpdatedAt
        self.addedAt = addedAt
    }
}
