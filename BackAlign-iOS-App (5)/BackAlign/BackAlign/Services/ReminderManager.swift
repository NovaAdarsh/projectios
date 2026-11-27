import Foundation
import UserNotifications

@MainActor
final class ReminderManager: ObservableObject {
    @Published var reminders: [ReminderItem] = ReminderItem.defaults {
        didSet {
            saveReminders()
            syncNotifications()
        }
    }
    @Published var authorizationStatus: UNAuthorizationStatus = .notDetermined

    private let storageKey = "backalign_reminders_v1"

    init() {
        loadReminders()
        refreshAuthorizationStatus()
    }

    func refreshAuthorizationStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.authorizationStatus = settings.authorizationStatus
            }
        }
    }

    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                self.authorizationStatus = granted ? .authorized : .denied
                if granted {
                    self.syncNotifications()
                }
            }
        }
    }

    func addReminder(_ item: ReminderItem) {
        reminders.append(item)
    }

    func deleteReminders(at offsets: IndexSet) {
        reminders.remove(atOffsets: offsets)
    }

    func toggleReminder(_ id: UUID) {
        guard let idx = reminders.firstIndex(where: { $0.id == id }) else { return }
        reminders[idx].isEnabled.toggle()
    }

    func syncNotifications() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()

        guard authorizationStatus == .authorized else { return }

        for reminder in reminders where reminder.isEnabled {
            for weekday in reminder.weekdays {
                var dateComponents = DateComponents()
                dateComponents.weekday = weekday
                dateComponents.hour = reminder.hour
                dateComponents.minute = reminder.minute

                let content = UNMutableNotificationContent()
                content.title = reminder.title
                content.body = reminder.message
                content.sound = .default

                let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
                let identifier = "\(reminder.id.uuidString)_wd_\(weekday)"
                let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
                center.add(request)
            }
        }
    }

    private func saveReminders() {
        if let data = try? JSONEncoder().encode(reminders) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func loadReminders() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([ReminderItem].self, from: data) else {
            return
        }
        reminders = decoded
    }
}
