import SwiftUI

struct RemindersView: View {
    @EnvironmentObject var reminderManager: ReminderManager
    @EnvironmentObject var dataStore: DataStore

    @State private var showAddSheet = false
    @State private var newTitle = "Afternoon Posture Break"
    @State private var newMessage = "Take 5 minutes for your gentle back exercises with live posture cues."
    @State private var newTime = Calendar.current.date(bySettingHour: 13, minute: 0, second: 0, of: Date()) ?? Date()

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 12) {
                        Image(systemName: "bell.badge.fill")
                            .font(.title2)
                            .foregroundStyle(.teal)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Stay Consistent Without Overdoing It")
                                .font(.subheadline.weight(.semibold))
                            Text(permissionSummary)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)

                    if reminderManager.authorizationStatus != .authorized {
                        Button("Enable iPhone Notifications") {
                            reminderManager.requestPermission()
                        }
                        .tint(.teal)
                    }
                }

                Section("Daily Rehab Reminders") {
                    ForEach(reminderManager.reminders) { reminder in
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(reminder.formattedTime)
                                    .font(.title3.bold())
                                Text(reminder.title)
                                    .font(.subheadline.weight(.medium))
                                Text(reminder.message)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { reminder.isEnabled },
                                set: { _ in reminderManager.toggleReminder(reminder.id) }
                            ))
                            .labelsHidden()
                            .tint(.teal)
                        }
                        .padding(.vertical, 4)
                    }
                    .onDelete(perform: reminderManager.deleteReminders)
                }

                Section("Weekly Goal") {
                    Stepper(
                        "Target: \(dataStore.profile.weeklySessionGoal) sessions / week",
                        value: $dataStore.profile.weeklySessionGoal,
                        in: 1...14
                    )
                }
            }
            .navigationTitle("Reminders")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddSheet) {
                addReminderSheet
            }
        }
    }

    private var permissionSummary: String {
        switch reminderManager.authorizationStatus {
        case .authorized:
            return "Notifications are enabled. Your active reminders are scheduled on this iPhone."
        case .denied:
            return "Notifications are turned off in iOS Settings. Enable them to receive daily cues."
        default:
            return "Allow notifications so BackAlign can nudge you at your preferred rehab times."
        }
    }

    private var addReminderSheet: some View {
        NavigationStack {
            Form {
                Section("Reminder Details") {
                    TextField("Title", text: $newTitle)
                    TextField("Motivational Message", text: $newMessage, axis: .vertical)
                        .lineLimit(2...4)
                    DatePicker("Time", selection: $newTime, displayedComponents: .hourAndMinute)
                }
            }
            .navigationTitle("New Reminder")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showAddSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let comps = Calendar.current.dateComponents([.hour, .minute], from: newTime)
                        let item = ReminderItem(
                            title: newTitle.isEmpty ? "Back Rehab Session" : newTitle,
                            message: newMessage.isEmpty ? "Time for your guided back-pain exercises." : newMessage,
                            hour: comps.hour ?? 9,
                            minute: comps.minute ?? 0,
                            isEnabled: true
                        )
                        reminderManager.addReminder(item)
                        showAddSheet = false
                    }
                }
            }
        }
    }
}
