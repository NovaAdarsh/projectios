import Foundation

enum ExercisePostureProfile: String, Codable, CaseIterable {
    case pelvicTilt = "Pelvic Tilt"
    case gluteBridge = "Glute Bridge"
    case birdDog = "Bird-Dog"
    case catCow = "Cat-Cow Mobility"
    case wallPosture = "Standing Neutral Spine"
}

struct Exercise: Identifiable, Codable, Hashable {
    let id: UUID
    let name: String
    let subtitle: String
    let targetArea: String
    let difficulty: String
    let recommendedReps: Int
    let holdSeconds: Int
    let cameraPlacementTip: String
    let instructions: [String]
    let safetyCautions: [String]
    let postureProfile: ExercisePostureProfile
    let systemImage: String

    init(
        id: UUID = UUID(),
        name: String,
        subtitle: String,
        targetArea: String,
        difficulty: String,
        recommendedReps: Int,
        holdSeconds: Int,
        cameraPlacementTip: String,
        instructions: [String],
        safetyCautions: [String],
        postureProfile: ExercisePostureProfile,
        systemImage: String
    ) {
        self.id = id
        self.name = name
        self.subtitle = subtitle
        self.targetArea = targetArea
        self.difficulty = difficulty
        self.recommendedReps = recommendedReps
        self.holdSeconds = holdSeconds
        self.cameraPlacementTip = cameraPlacementTip
        self.instructions = instructions
        self.safetyCautions = safetyCautions
        self.postureProfile = postureProfile
        self.systemImage = systemImage
    }
}

extension Exercise {
    static let prescribedLibrary: [Exercise] = [
        Exercise(
            name: "Supine Pelvic Tilt",
            subtitle: "Gentle lower-back stabilization",
            targetArea: "Lumbar Spine & Deep Core",
            difficulty: "Beginner",
            recommendedReps: 10,
            holdSeconds: 5,
            cameraPlacementTip: "Place iPhone on the floor or low stand to your side (2 meters away) so your full torso and knees are visible.",
            instructions: [
                "Lie on your back with knees bent and feet flat on the floor.",
                "Gently tighten your abdominal muscles and press your lower back toward the mat.",
                "Hold the neutral tilt for 5 seconds while breathing normally.",
                "Slowly release back to a relaxed starting position."
            ],
            safetyCautions: [
                "Avoid holding your breath or straining your neck.",
                "Stop immediately if you feel sharp, shooting, or radiating leg pain."
            ],
            postureProfile: .pelvicTilt,
            systemImage: "figure.core.training"
        ),
        Exercise(
            name: "Glute Bridge",
            subtitle: "Posterior chain & hip support",
            targetArea: "Glutes, Hamstrings & Lumbar Support",
            difficulty: "Beginner",
            recommendedReps: 10,
            holdSeconds: 5,
            cameraPlacementTip: "Position iPhone horizontally to your side so shoulders, hips, and knees stay inside the frame.",
            instructions: [
                "Lie on your back with knees bent, feet hip-width apart.",
                "Engage your core and squeeze your glutes to lift your hips.",
                "Form a straight line from shoulders through hips to knees—avoid arching your lower back.",
                "Hold 5 seconds at the top, then lower one vertebra at a time."
            ],
            safetyCautions: [
                "Do not hyperextend your lower back above the shoulder-knee line.",
                "Keep weight evenly balanced through your heels."
            ],
            postureProfile: .gluteBridge,
            systemImage: "figure.pilates"
        ),
        Exercise(
            name: "Bird-Dog",
            subtitle: "Anti-rotation core control",
            targetArea: "Multifidus, Core & Hips",
            difficulty: "Intermediate",
            recommendedReps: 8,
            holdSeconds: 5,
            cameraPlacementTip: "Set iPhone at floor level to your side so your spine from head to hips is clearly visible.",
            instructions: [
                "Start on hands and knees with wrists under shoulders and knees under hips.",
                "Brace your core so your back stays flat like a tabletop.",
                "Slowly extend your right arm forward and left leg straight back.",
                "Hold 5 seconds without letting your hips twist or sag, then switch sides."
            ],
            safetyCautions: [
                "Keep your gaze down toward the mat to maintain a neutral neck.",
                "Lift the leg only to hip height to prevent lumbar sagging."
            ],
            postureProfile: .birdDog,
            systemImage: "figure.strengthtraining.functional"
        ),
        Exercise(
            name: "Cat-Cow Mobility",
            subtitle: "Controlled spinal flexion & extension",
            targetArea: "Thoracic & Lumbar Mobility",
            difficulty: "Beginner",
            recommendedReps: 8,
            holdSeconds: 3,
            cameraPlacementTip: "Place iPhone to your side at mat height so your full back curve is visible.",
            instructions: [
                "Begin on hands and knees with a neutral, flat spine.",
                "Exhale and gently round your spine toward the ceiling (Cat).",
                "Inhale and slowly soften your belly toward the floor while lifting your chest slightly (Cow).",
                "Move smoothly within a pain-free range of motion."
            ],
            safetyCautions: [
                "Never force the end range of either arch or round.",
                "Keep elbows soft and shoulders relaxed away from your ears."
            ],
            postureProfile: .catCow,
            systemImage: "figure.yoga"
        ),
        Exercise(
            name: "Standing Neutral Spine Check",
            subtitle: "Everyday posture alignment drill",
            targetArea: "Cervical, Thoracic & Lumbar Alignment",
            difficulty: "Beginner",
            recommendedReps: 5,
            holdSeconds: 10,
            cameraPlacementTip: "Prop iPhone at chest height facing you or from your side (1.5–2 meters away).",
            instructions: [
                "Stand tall with feet hip-width apart and weight evenly distributed.",
                "Align ears over shoulders, shoulders over hips, and soften your knees.",
                "Gently draw your shoulder blades down and slightly back.",
                "Hold this balanced posture for 10 seconds while breathing steadily."
            ],
            safetyCautions: [
                "Avoid locking your knees or thrusting your ribs forward.",
                "Relax your jaw and keep your chin level."
            ],
            postureProfile: .wallPosture,
            systemImage: "figure.stand"
        )
    ]
}
