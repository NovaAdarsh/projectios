import Foundation
import Combine

@MainActor
final class DataStore: ObservableObject {
    @Published var exercises: [Exercise] = Exercise.prescribedLibrary
    @Published var sessions: [RehabSession] = [] {
        didSet { saveState() }
    }
    @Published var painCheckIns: [DailyPainCheckIn] = [] {
        didSet { saveState() }
    }
    @Published var profile: PatientProfile = PatientProfile() {
        didSet { saveState() }
    }

    private struct PersistedState: Codable {
        var sessions: [RehabSession]
        var painCheckIns: [DailyPainCheckIn]
        var profile: PatientProfile
    }

    private let fileURL: URL = {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return docs.appendingPathComponent("backalign_store.json")
    }()

    init() {
        loadState()
    }

    func addSession(_ session: RehabSession) {
        sessions.insert(session, at: 0)
    }

    func addPainCheckIn(_ checkIn: DailyPainCheckIn) {
        painCheckIns.insert(checkIn, at: 0)
    }

    func clearAllData() {
        sessions = []
        painCheckIns = []
    }

    /// Loads realistic demonstration rehab history so reviewers can immediately preview charts and PDF exports.
    func loadDemoHistory() {
        let cal = Calendar.current
        let now = Date()
        let demoSessions: [RehabSession] = [
            RehabSession(
                date: cal.date(byAdding: .day, value: -6, to: now) ?? now,
                exerciseName: "Supine Pelvic Tilt",
                postureProfile: .pelvicTilt,
                completedReps: 8,
                targetReps: 10,
                durationSeconds: 185,
                averagePostureScore: 76,
                painBefore: 6,
                painAfter: 5,
                notes: "Mild stiffness at start; felt steadier by rep 6.",
                keyCorrections: ["Keep ribs relaxed", "Slow down release phase"]
            ),
            RehabSession(
                date: cal.date(byAdding: .day, value: -5, to: now) ?? now,
                exerciseName: "Cat-Cow Mobility",
                postureProfile: .catCow,
                completedReps: 8,
                targetReps: 8,
                durationSeconds: 160,
                averagePostureScore: 81,
                painBefore: 5,
                painAfter: 4,
                notes: "Smooth breathing throughout.",
                keyCorrections: ["Keep elbows soft"]
            ),
            RehabSession(
                date: cal.date(byAdding: .day, value: -4, to: now) ?? now,
                exerciseName: "Glute Bridge",
                postureProfile: .gluteBridge,
                completedReps: 10,
                targetReps: 10,
                durationSeconds: 210,
                averagePostureScore: 84,
                painBefore: 5,
                painAfter: 4,
                notes: "Camera cue helped stop lower-back over-arching.",
                keyCorrections: ["Avoid lifting hips past shoulder-knee line"]
            ),
            RehabSession(
                date: cal.date(byAdding: .day, value: -2, to: now) ?? now,
                exerciseName: "Bird-Dog",
                postureProfile: .birdDog,
                completedReps: 8,
                targetReps: 8,
                durationSeconds: 230,
                averagePostureScore: 88,
                painBefore: 4,
                painAfter: 3,
                notes: "Better hip stability on left side.",
                keyCorrections: ["Keep hips level on extension"]
            ),
            RehabSession(
                date: cal.date(byAdding: .day, value: -1, to: now) ?? now,
                exerciseName: "Standing Neutral Spine Check",
                postureProfile: .wallPosture,
                completedReps: 5,
                targetReps: 5,
                durationSeconds: 145,
                averagePostureScore: 91,
                painBefore: 3,
                painAfter: 2,
                notes: "Felt confident holding alignment without mirror.",
                keyCorrections: ["Level chin gently"]
            )
        ]

        let demoCheckIns: [DailyPainCheckIn] = [
            DailyPainCheckIn(date: cal.date(byAdding: .day, value: -6, to: now) ?? now, painLevel: 6, stiffnessLevel: 7, confidenceLevel: 2),
            DailyPainCheckIn(date: cal.date(byAdding: .day, value: -5, to: now) ?? now, painLevel: 5, stiffnessLevel: 6, confidenceLevel: 3),
            DailyPainCheckIn(date: cal.date(byAdding: .day, value: -4, to: now) ?? now, painLevel: 5, stiffnessLevel: 5, confidenceLevel: 3),
            DailyPainCheckIn(date: cal.date(byAdding: .day, value: -2, to: now) ?? now, painLevel: 4, stiffnessLevel: 4, confidenceLevel: 4),
            DailyPainCheckIn(date: cal.date(byAdding: .day, value: -1, to: now) ?? now, painLevel: 3, stiffnessLevel: 3, confidenceLevel: 5)
        ]

        sessions = demoSessions.sorted { $0.date > $1.date }
        painCheckIns = demoCheckIns.sorted { $0.date > $1.date }
    }

    // MARK: - Computed Metrics

    var currentStreakDays: Int {
        let cal = Calendar.current
        let uniqueDays = Set(sessions.map { cal.startOfDay(for: $0.date) }).sorted(by: >)
        guard let latest = uniqueDays.first else { return 0 }

        let today = cal.startOfDay(for: Date())
        let yesterday = cal.date(byAdding: .day, value: -1, to: today)!
        guard latest == today || latest == yesterday else { return 0 }

        var streak = 0
        var cursor = latest
        for day in uniqueDays {
            if day == cursor {
                streak += 1
                cursor = cal.date(byAdding: .day, value: -1, to: cursor)!
            } else {
                break
            }
        }
        return streak
    }

    var sessionsThisWeek: Int {
        let cal = Calendar.current
        guard let weekAgo = cal.date(byAdding: .day, value: -6, to: cal.startOfDay(for: Date())) else {
            return 0
        }
        return sessions.filter { $0.date >= weekAgo }.count
    }

    var averagePostureAccuracy: Double {
        guard !sessions.isEmpty else { return 0 }
        let total = sessions.reduce(0.0) { $0 + $1.averagePostureScore }
        return total / Double(sessions.count)
    }

    var latestPainScore: Int? {
        if let latestCheckIn = painCheckIns.first {
            return latestCheckIn.painLevel
        }
        return sessions.first?.painAfter
    }

    var completedTodayCount: Int {
        let cal = Calendar.current
        return sessions.filter { cal.isDateInToday($0.date) }.count
    }

    var achievements: [AchievementBadge] {
        [
            AchievementBadge(
                id: "first_step",
                title: "First Guided Session",
                subtitle: "Complete your first camera-coached exercise",
                systemImage: "checkmark.seal.fill",
                isUnlocked: !sessions.isEmpty
            ),
            AchievementBadge(
                id: "form_master",
                title: "Neutral Spine Pro",
                subtitle: "Score 85% or higher posture alignment",
                systemImage: "figure.stand",
                isUnlocked: sessions.contains { $0.averagePostureScore >= 85 }
            ),
            AchievementBadge(
                id: "three_day",
                title: "3-Day Momentum",
                subtitle: "Practice 3 consecutive days",
                systemImage: "flame.fill",
                isUnlocked: currentStreakDays >= 3
            ),
            AchievementBadge(
                id: "weekly_goal",
                title: "Weekly Rehab Goal",
                subtitle: "Reach your weekly target of \(profile.weeklySessionGoal) sessions",
                systemImage: "star.circle.fill",
                isUnlocked: sessionsThisWeek >= profile.weeklySessionGoal
            )
        ]
    }

    var dailyMotivationQuote: String {
        let quotes = [
            "Controlled, pain-free repetition teaches your spine to trust movement again.",
            "Form matters more than speed—let the live posture guide pace every rep.",
            "Five mindful minutes today builds tomorrow's back resilience.",
            "Stop immediately if you feel sharp or radiating pain; gentle consistency wins."
        ]
        let dayIndex = Calendar.current.component(.day, from: Date()) % quotes.count
        return quotes[dayIndex]
    }

    // MARK: - Persistence

    private func saveState() {
        let state = PersistedState(sessions: sessions, painCheckIns: painCheckIns, profile: profile)
        if let data = try? JSONEncoder().encode(state) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }

    private func loadState() {
        guard let data = try? Data(contentsOf: fileURL),
              let state = try? JSONDecoder().decode(PersistedState.self, from: data) else {
            return
        }
        self.sessions = state.sessions
        self.painCheckIns = state.painCheckIns
        self.profile = state.profile
    }
}
