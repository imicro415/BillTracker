import Foundation

extension Date {
    var relativeLabel: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        formatter.dateTimeStyle = .named
        let result = formatter.localizedString(for: self, relativeTo: .now)
        return "Updated \(result)"
    }
}
