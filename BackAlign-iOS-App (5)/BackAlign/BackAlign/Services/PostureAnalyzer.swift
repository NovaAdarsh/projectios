import Foundation
import Vision
import CoreGraphics
import Combine

enum PostureStatus: String {
    case aligned = "Aligned"
    case adjust = "Adjust Form"
    case caution = "Reset Posture"
    case searching = "Position Body in Frame"
}

struct BodyLandmarkPoint: Identifiable {
    let id: String
    let location: CGPoint // Normalized 0...1 in UIKit/SwiftUI coordinates (origin top-left)
    let confidence: Float
}

struct SkeletonConnection: Identifiable {
    let id: String
    let from: CGPoint
    let to: CGPoint
    let isSpineSegment: Bool
}

@MainActor
final class PostureAnalyzer: ObservableObject {
    @Published var status: PostureStatus = .searching
    @Published var liveFeedback: String = "Step back so your shoulders and torso are visible."
    @Published var currentScore: Double = 0
    @Published var torsoAngleDegrees: Double = 0
    @Published var hipAngleDegrees: Double = 0
    @Published var completedReps: Int = 0
    @Published var holdProgress: Double = 0 // 0...1
    @Published var landmarks: [BodyLandmarkPoint] = []
    @Published var connections: [SkeletonConnection] = []
    @Published var recordedCorrections: [String] = []

    private var smoothedScore: Double = 0
    private var scoreSamples: [Double] = []
    private var alignedStartTime: Date?
    private var repCooldownUntil: Date = .distantPast
    private var activeExercise: Exercise = Exercise.prescribedLibrary[0]
    private var demoTimer: Timer?
    private var demoPhase: Double = 0

    var averageSessionScore: Double {
        guard !scoreSamples.isEmpty else { return currentScore }
        return scoreSamples.reduce(0, +) / Double(scoreSamples.count)
    }

    func configure(for exercise: Exercise) {
        activeExercise = exercise
        resetSessionMetrics()
    }

    func resetSessionMetrics() {
        status = .searching
        liveFeedback = exerciseStartHint(for: activeExercise.postureProfile)
        currentScore = 0
        smoothedScore = 0
        torsoAngleDegrees = 0
        hipAngleDegrees = 0
        completedReps = 0
        holdProgress = 0
        scoreSamples = []
        recordedCorrections = []
        alignedStartTime = nil
        repCooldownUntil = .distantPast
        landmarks = []
        connections = []
    }

    // MARK: - Live Vision Frame Processing

    nonisolated func processPixelBuffer(_ pixelBuffer: CVPixelBuffer) {
        let request = VNDetectHumanBodyPoseRequest()
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up, options: [:])

        do {
            try handler.perform([request])
            guard let observation = request.results?.first else {
                Task { @MainActor in
                    self.status = .searching
                    self.liveFeedback = "No body detected—step back slightly so your shoulders and torso are visible."
                    self.landmarks = []
                    self.connections = []
                    self.alignedStartTime = nil
                    self.holdProgress = 0
                }
                return
            }

            let points = try observation.recognizedPoints(.all)
            Task { @MainActor in
                self.evaluate(recognizedPoints: points)
            }
        } catch {
            // Ignore transient Vision frame errors
        }
    }

    private func evaluate(recognizedPoints: [VNHumanBodyPoseObservation.JointName: VNRecognizedPoint]) {
        func point(_ joint: VNHumanBodyPoseObservation.JointName) -> CGPoint? {
            guard let p = recognizedPoints[joint], p.confidence > 0.15 else { return nil }
            return CGPoint(x: p.location.x, y: 1.0 - p.location.y)
        }

        let nose = point(.nose)
        let neck = point(.neck)
        let root = point(.root)
        let leftShoulder = point(.leftShoulder)
        let rightShoulder = point(.rightShoulder)
        let leftHip = point(.leftHip)
        let rightHip = point(.rightHip)
        let leftKnee = point(.leftKnee)
        let rightKnee = point(.rightKnee)
        let leftAnkle = point(.leftAnkle)
        let rightAnkle = point(.rightAnkle)
        let leftElbow = point(.leftElbow)
        let rightElbow = point(.rightElbow)
        let leftWrist = point(.leftWrist)
        let rightWrist = point(.rightWrist)

        let jointPairs: [(String, VNHumanBodyPoseObservation.JointName, CGPoint?)] = [
            ("nose", .nose, nose),
            ("neck", .neck, neck),
            ("root", .root, root),
            ("lShoulder", .leftShoulder, leftShoulder),
            ("rShoulder", .rightShoulder, rightShoulder),
            ("lHip", .leftHip, leftHip),
            ("rHip", .rightHip, rightHip),
            ("lKnee", .leftKnee, leftKnee),
            ("rKnee", .rightKnee, rightKnee),
            ("lAnkle", .leftAnkle, leftAnkle),
            ("rAnkle", .rightAnkle, rightAnkle),
            ("lElbow", .leftElbow, leftElbow),
            ("rElbow", .rightElbow, rightElbow),
            ("lWrist", .leftWrist, leftWrist),
            ("rWrist", .rightWrist, rightWrist)
        ]

        landmarks = jointPairs.compactMap { id, joint, loc in
            guard let loc, let raw = recognizedPoints[joint] else { return nil }
            return BodyLandmarkPoint(id: id, location: loc, confidence: raw.confidence)
        }

        var segs: [SkeletonConnection] = []
        func connect(_ id: String, _ a: CGPoint?, _ b: CGPoint?, spine: Bool = false) {
            if let a, let b {
                segs.append(SkeletonConnection(id: id, from: a, to: b, isSpineSegment: spine))
            }
        }
        connect("headNeck", nose, neck, spine: true)
        connect("spine", neck, root, spine: true)
        connect("shoulders", leftShoulder, rightShoulder)
        connect("hips", leftHip, rightHip)
        connect("lUpperArm", leftShoulder, leftElbow)
        connect("lForearm", leftElbow, leftWrist)
        connect("rUpperArm", rightShoulder, rightElbow)
        connect("rForearm", rightElbow, rightWrist)
        connect("lThigh", leftHip, leftKnee)
        connect("lShin", leftKnee, leftAnkle)
        connect("rThigh", rightHip, rightKnee)
        connect("rShin", rightKnee, rightAnkle)
        connections = segs

        let shoulderAnchor = neck ?? midpoint(leftShoulder, rightShoulder)
        let hipAnchor = root ?? midpoint(leftHip, rightHip)
        let kneeAnchor = midpoint(leftKnee, rightKnee) ?? leftKnee ?? rightKnee

        let shoulderTiltDeg: Double
        if let ls = leftShoulder, let rs = rightShoulder {
            shoulderTiltDeg = abs(atan2(rs.y - ls.y, rs.x - ls.x) * 180 / .pi)
        } else {
            shoulderTiltDeg = 0
        }

        // Support upper-body tracking (shoulders + neck) when user is close to the camera
        if let s = shoulderAnchor, hipAnchor == nil {
            let headOffsetDeg: Double
            if let n = nose {
                headOffsetDeg = angleFromVerticalDegrees(from: s, to: n)
            } else {
                headOffsetDeg = 0
            }
            torsoAngleDegrees = headOffsetDeg
            let score = max(35, 100 - max(0, shoulderTiltDeg - 4) * 2.5 - max(0, headOffsetDeg - 8) * 1.8)
            if shoulderTiltDeg > 10 {
                applyEvaluation(score: score, status: .adjust, cue: "Level your shoulders—step back slightly to include hips.")
            } else {
                applyEvaluation(score: score, status: .aligned, cue: "Shoulders level! Step back a little further for full spine tracking.")
            }
            return
        }

        guard let s = shoulderAnchor, let h = hipAnchor else {
            status = .searching
            liveFeedback = "Keep your shoulders and torso inside the camera view."
            return
        }

        let torsoDeg = angleFromVerticalDegrees(from: h, to: s)
        torsoAngleDegrees = torsoDeg

        let hipDeg: Double
        if let k = kneeAnchor {
            hipDeg = interiorAngleDegrees(a: s, vertex: h, c: k)
        } else {
            hipDeg = 180
        }
        hipAngleDegrees = hipDeg

        let evaluation = evaluateExerciseBiomechanics(
            profile: activeExercise.postureProfile,
            torsoAngle: torsoDeg,
            hipAngle: hipDeg,
            shoulderTilt: shoulderTiltDeg
        )

        applyEvaluation(score: evaluation.score, status: evaluation.status, cue: evaluation.cue)
    }

    private func evaluateExerciseBiomechanics(
        profile: ExercisePostureProfile,
        torsoAngle: Double,
        hipAngle: Double,
        shoulderTilt: Double
    ) -> (score: Double, status: PostureStatus, cue: String) {
        switch profile {
        case .wallPosture:
            let torsoPenalty = min(55, max(0, torsoAngle - 6) * 2.5)
            let tiltPenalty = min(35, max(0, shoulderTilt - 5) * 2.2)
            let score = max(25, 100 - torsoPenalty - tiltPenalty)
            if torsoAngle > 18 {
                return (score, .caution, "Avoid leaning forward—stack shoulders directly over hips.")
            } else if shoulderTilt > 10 {
                return (score, .adjust, "Level your shoulders and relax them away from your ears.")
            } else {
                return (score, .aligned, "Great neutral spine—hold steady and breathe evenly.")
            }

        case .gluteBridge:
            let deviation = abs(175 - hipAngle)
            let score = max(30, 100 - deviation * 1.8)
            if hipAngle > 192 {
                return (score, .caution, "Lower hips slightly—avoid arching your lower back.")
            } else if hipAngle < 150 {
                return (score, .adjust, "Engage glutes and lift hips gently toward a straight line.")
            } else {
                return (score, .aligned, "Strong bridge alignment—hold and squeeze your glutes.")
            }

        case .pelvicTilt:
            let horizontalDeviation = abs(90 - torsoAngle)
            let score = max(35, 100 - horizontalDeviation * 2.0)
            if horizontalDeviation > 22 {
                return (score, .adjust, "Keep your upper back relaxed flat against the mat.")
            } else if hipAngle > 160 {
                return (score, .adjust, "Bend your knees with feet flat on the floor.")
            } else {
                return (score, .aligned, "Nice gentle pelvic tilt—press lower back softly toward the mat.")
            }

        case .birdDog:
            let horizontalDeviation = abs(90 - torsoAngle)
            let score = max(30, 100 - horizontalDeviation * 2.2)
            if horizontalDeviation > 20 {
                return (score, .caution, "Brace your core to keep your back flat like a tabletop.")
            } else if shoulderTilt > 14 {
                return (score, .adjust, "Keep hips and shoulders square to the floor.")
            } else {
                return (score, .aligned, "Steady anti-rotation control—hold with a neutral neck.")
            }

        case .catCow:
            let horizontalDeviation = abs(90 - torsoAngle)
            let score = max(40, 100 - max(0, horizontalDeviation - 12) * 2.0)
            if horizontalDeviation > 28 {
                return (score, .adjust, "Move slowly within a comfortable, pain-free spinal range.")
            } else {
                return (score, .aligned, "Smooth spinal mobility—coordinate movement with your breath.")
            }
        }
    }

    private func applyEvaluation(score: Double, status newStatus: PostureStatus, cue: String) {
        smoothedScore = smoothedScore == 0 ? score : (smoothedScore * 0.75 + score * 0.25)
        currentScore = smoothedScore
        scoreSamples.append(smoothedScore)
        status = newStatus
        liveFeedback = cue

        if newStatus != .aligned, !recordedCorrections.contains(cue), recordedCorrections.count < 5 {
            recordedCorrections.append(cue)
        }

        let now = Date()
        if newStatus == .aligned && now >= repCooldownUntil {
            if alignedStartTime == nil {
                alignedStartTime = now
            }
            let elapsed = now.timeIntervalSince(alignedStartTime ?? now)
            let targetHold = Double(max(2, activeExercise.holdSeconds))
            holdProgress = min(1.0, elapsed / targetHold)

            if elapsed >= targetHold {
                completedReps += 1
                alignedStartTime = nil
                holdProgress = 0
                repCooldownUntil = now.addingTimeInterval(1.5)
            }
        } else if newStatus != .aligned {
            alignedStartTime = nil
            holdProgress = max(0, holdProgress - 0.08)
        }
    }

    // MARK: - Simulator Demo Mode (No Physical Camera Required)

    func startDemoSimulation() {
        stopDemoSimulation()
        demoPhase = 0
        demoTimer = Timer.scheduledTimer(withTimeInterval: 0.12, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.stepDemoFrame()
            }
        }
    }

    func stopDemoSimulation() {
        demoTimer?.invalidate()
        demoTimer = nil
    }

    private func stepDemoFrame() {
        demoPhase += 0.12
        let sway = sin(demoPhase * 0.8) * 0.025
        let isBrieflyMisaligned = Int(demoPhase) % 9 == 7

        let neck = CGPoint(x: 0.50 + (isBrieflyMisaligned ? 0.06 : sway * 0.4), y: 0.24)
        let lShoulder = CGPoint(x: 0.41 + sway * 0.4, y: 0.28 + (isBrieflyMisaligned ? 0.03 : 0))
        let rShoulder = CGPoint(x: 0.59 + sway * 0.4, y: 0.28)
        let root = CGPoint(x: 0.50, y: 0.52)
        let lHip = CGPoint(x: 0.44, y: 0.52)
        let rHip = CGPoint(x: 0.56, y: 0.52)
        let lKnee = CGPoint(x: 0.43, y: 0.72)
        let rKnee = CGPoint(x: 0.57, y: 0.72)
        let lAnkle = CGPoint(x: 0.43, y: 0.89)
        let rAnkle = CGPoint(x: 0.57, y: 0.89)

        landmarks = [
            BodyLandmarkPoint(id: "neck", location: neck, confidence: 0.96),
            BodyLandmarkPoint(id: "lShoulder", location: lShoulder, confidence: 0.94),
            BodyLandmarkPoint(id: "rShoulder", location: rShoulder, confidence: 0.95),
            BodyLandmarkPoint(id: "root", location: root, confidence: 0.95),
            BodyLandmarkPoint(id: "lHip", location: lHip, confidence: 0.92),
            BodyLandmarkPoint(id: "rHip", location: rHip, confidence: 0.93),
            BodyLandmarkPoint(id: "lKnee", location: lKnee, confidence: 0.90),
            BodyLandmarkPoint(id: "rKnee", location: rKnee, confidence: 0.90),
            BodyLandmarkPoint(id: "lAnkle", location: lAnkle, confidence: 0.88),
            BodyLandmarkPoint(id: "rAnkle", location: rAnkle, confidence: 0.88)
        ]

        connections = [
            SkeletonConnection(id: "spine", from: neck, to: root, isSpineSegment: true),
            SkeletonConnection(id: "shoulders", from: lShoulder, to: rShoulder, isSpineSegment: false),
            SkeletonConnection(id: "hips", from: lHip, to: rHip, isSpineSegment: false),
            SkeletonConnection(id: "lThigh", from: lHip, to: lKnee, isSpineSegment: false),
            SkeletonConnection(id: "rThigh", from: rHip, to: rKnee, isSpineSegment: false),
            SkeletonConnection(id: "lShin", from: lKnee, to: lAnkle, isSpineSegment: false),
            SkeletonConnection(id: "rShin", from: rKnee, to: rAnkle, isSpineSegment: false)
        ]

        torsoAngleDegrees = isBrieflyMisaligned ? 14.2 : 3.4 + abs(sway * 100)
        hipAngleDegrees = 176.0

        if isBrieflyMisaligned {
            applyEvaluation(
                score: 71,
                status: .adjust,
                cue: "Gently level your shoulders and brace your core."
            )
        } else {
            applyEvaluation(
                score: 92 + sin(demoPhase) * 3,
                status: .aligned,
                cue: "Great neutral spine—hold steady and breathe evenly."
            )
        }
    }

    // MARK: - Geometry Helpers

    private func midpoint(_ a: CGPoint?, _ b: CGPoint?) -> CGPoint? {
        guard let a, let b else { return a ?? b }
        return CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
    }

    private func angleFromVerticalDegrees(from bottom: CGPoint, to top: CGPoint) -> Double {
        let dx = Double(top.x - bottom.x)
        let dy = Double(bottom.y - top.y)
        let radians = atan2(abs(dx), max(0.0001, dy))
        return radians * 180.0 / .pi
    }

    private func interiorAngleDegrees(a: CGPoint, vertex: CGPoint, c: CGPoint) -> Double {
        let v1 = CGVector(dx: a.x - vertex.x, dy: a.y - vertex.y)
        let v2 = CGVector(dx: c.x - vertex.x, dy: c.y - vertex.y)
        let dot = Double(v1.dx * v2.dx + v1.dy * v2.dy)
        let mag1 = hypot(Double(v1.dx), Double(v1.dy))
        let mag2 = hypot(Double(v2.dx), Double(v2.dy))
        guard mag1 > 0.0001, mag2 > 0.0001 else { return 180 }
        let cosAngle = max(-1.0, min(1.0, dot / (mag1 * mag2)))
        return acos(cosAngle) * 180.0 / .pi
    }

    private func exerciseStartHint(for profile: ExercisePostureProfile) -> String {
        switch profile {
        case .pelvicTilt:
            return "Lie on your back with knees bent; keep torso and knees in side view."
        case .gluteBridge:
            return "Position camera to your side so shoulders, hips, and knees are visible."
        case .birdDog:
            return "Start on hands and knees in side view for spine-flatness tracking."
        case .catCow:
            return "Begin on hands and knees in side view and move slowly with your breath."
        case .wallPosture:
            return "Stand facing the camera 1.5–2m back with shoulders and hips visible."
        }
    }
}
