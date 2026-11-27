import Foundation

struct ReminderItem: Identifiable, Codable, Hashable {
    let id: UUID
    var title: String
    var message: String
    var hour: Int
    var minute: Int
    var isEnabled: Bool
    var weekdays: [Int] // 1 = Sunday ... 7 = Saturday

    init(
        id: UUID = UUID(),
        title: String,
        message: String,
        hour: Int,
        minute: Int,
        isEnabled: Bool = true,
        weekdays: [Int] = [1, 2, 3, 4, 5, 6, 7]
    ) {
        self.id = id
        self.title = title
        self.message = message
        self.hour = hour
        self.minute = minute
        self.isEnabled = isEnabled
        self.weekdays = weekdays
    }

    var formattedTime: String {
        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        let date = Calendar.current.date(from: components) ?? Date()
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    static let defaults: [ReminderItem] = [
        ReminderItem(
            title: "Morning Mobility Check-In",
            message: "5 minutes of gentle pelvic tilts & cat-cow to ease morning stiffness.",
            hour: 8,
            minute: 30,
            isEnabled: true
        ),
        ReminderItem(
            title: "Evening Guided Rehab",
            message: "Time for your physiotherapist-prescribed back exercises with live posture feedback.",
            hour: 18,
            minute: 30,
            isEnabled: true
        )
    ]
}
