import Foundation

struct RehabSession: Identifiable, Codable {
    let id: UUID
    let date: Date
    let exerciseName: String
    let postureProfile: ExercisePostureProfile
    let completedReps: Int
    let targetReps: Int
    let durationSeconds: Int
    let averagePostureScore: Double // 0...100
    let painBefore: Int // 0...10
    let painAfter: Int // 0...10
    let notes: String
    let keyCorrections: [String]

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        exerciseName: String,
        postureProfile: ExercisePostureProfile,
        completedReps: Int,
        targetReps: Int,
        durationSeconds: Int,
        averagePostureScore: Double,
        painBefore: Int,
        painAfter: Int,
        notes: String = "",
        keyCorrections: [String] = []
    ) {
        self.id = id
        self.date = date
        self.exerciseName = exerciseName
        self.postureProfile = postureProfile
        self.completedReps = completedReps
        self.targetReps = targetReps
        self.durationSeconds = durationSeconds
        self.averagePostureScore = averagePostureScore
        self.painBefore = painBefore
        self.painAfter = painAfter
        self.notes = notes
        self.keyCorrections = keyCorrections
    }
}

struct DailyPainCheckIn: Identifiable, Codable {
    let id: UUID
    let date: Date
    let painLevel: Int // 0...10
    let stiffnessLevel: Int // 0...10
    let confidenceLevel: Int // 1...5

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        painLevel: Int,
        stiffnessLevel: Int,
        confidenceLevel: Int
    ) {
        self.id = id
        self.date = date
        self.painLevel = painLevel
        self.stiffnessLevel = stiffnessLevel
        self.confidenceLevel = confidenceLevel
    }
}

struct PatientProfile: Codable {
    var patientName: String = ""
    var physiotherapistName: String = ""
    var clinicName: String = ""
    var clinicianEmail: String = ""
    var diagnosisNote: String = "Mechanical Lower Back Pain — Home Rehab"
    var weeklySessionGoal: Int = 5
}

struct AchievementBadge: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let systemImage: String
    let isUnlocked: Bool
}
