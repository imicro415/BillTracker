import Foundation

/// Extension of Date struct to allow for a relativeLabel with a custom return
extension Date {
    var relativeLabel: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        formatter.dateTimeStyle = .named
        let result = formatter.localizedString(for: self, relativeTo: .now)
        return "Updated \(result)"
    }
}
