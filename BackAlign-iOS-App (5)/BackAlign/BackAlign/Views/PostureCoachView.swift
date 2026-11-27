import SwiftUI
import UIKit

struct PostureCoachView: View {
    @EnvironmentObject var dataStore: DataStore
    @Binding var selectedExercise: Exercise

    @StateObject private var cameraManager = CameraManager()
    @StateObject private var analyzer = PostureAnalyzer()
    @StateObject private var speechCoach = SpeechCoach()

    @State private var isSessionActive = false
    @State private var isDemoMode = false
    @State private var sessionStartDate = Date()
    @State private var elapsedSeconds = 0
    @State private var timer: Timer?

    @State private var showFinishSheet = false
    @State private var painBefore: Double = 4
    @State private var painAfter: Double = 3
    @State private var sessionNotes: String = ""

    var body: some View {
        NavigationStack {
            ZStack {
                cameraLayer
                SkeletonOverlayView(
                    landmarks: analyzer.landmarks,
                    connections: analyzer.connections,
                    status: analyzer.status
                )
                overlayHUD
            }
            .navigationTitle("Posture Coach")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        ForEach(dataStore.exercises) { ex in
                            Button {
                                selectedExercise = ex
                                analyzer.configure(for: ex)
                            } label: {
                                if ex.id == selectedExercise.id {
                                    Label(ex.name, systemImage: "checkmark")
                                } else {
                                    Text(ex.name)
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(selectedExercise.name)
                                .lineLimit(1)
                            Image(systemName: "chevron.down")
                                .font(.caption)
                        }
                    }
                }

                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        speechCoach.isVoiceEnabled.toggle()
                    } label: {
                        Image(systemName: speechCoach.isVoiceEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                    }

                    if !isDemoMode {
                        Button {
                            cameraManager.toggleCamera()
                        } label: {
                            Image(systemName: "arrow.triangle.2.circlepath.camera")
                        }
                    }
                }
            }
            .onAppear {
                analyzer.configure(for: selectedExercise)
                cameraManager.onFrameCaptured = { [weak analyzer] pixelBuffer in
                    analyzer?.processPixelBuffer(pixelBuffer)
                }
                #if targetEnvironment(simulator)
                isDemoMode = true
                #else
                if !isDemoMode {
                    cameraManager.requestAccessAndStart()
                }
                #endif
            }
            .onDisappear {
                stopTracking(stopCamera: true)
            }
            .onChange(of: analyzer.liveFeedback) { _, newCue in
                if isSessionActive {
                    speechCoach.speakCueIfNeeded(newCue, status: analyzer.status)
                }
            }
            .onChange(of: analyzer.completedReps) { _, newCount in
                if isSessionActive && newCount > 0 {
                    speechCoach.announceRepCompleted(newCount, target: selectedExercise.recommendedReps)
                }
            }
            .sheet(isPresented: $showFinishSheet) {
                finishSessionSheet
            }
        }
    }

    @ViewBuilder
    private var cameraLayer: some View {
        if isDemoMode {
            ZStack {
                LinearGradient(
                    colors: [Color(red: 0.08, green: 0.14, blue: 0.18), Color(red: 0.12, green: 0.22, blue: 0.25)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                VStack {
                    Spacer()
                    Text("DEMO MODE — SIMULATED POSE TRACKING")
                        .font(.caption2.bold())
                        .tracking(1.1)
                        .foregroundStyle(.white.opacity(0.45))
                        .padding(.bottom, 180)
                }
            }
        } else {
            GeometryReader { geo in
                ZStack {
                    Color.black

                    if let cgImage = cameraManager.previewImage {
                        Image(decorative: cgImage, scale: 1.0, orientation: .up)
                            .resizable()
                            .scaledToFill()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                    } else if cameraManager.errorMessage == nil {
                        VStack(spacing: 10) {
                            ProgressView()
                                .tint(.white)
                            Text("Starting Camera...")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.8))
                        }
                    }

                    if let error = cameraManager.errorMessage {
                        VStack(spacing: 12) {
                            Image(systemName: "camera.fill.badge.ellipsis")
                                .font(.largeTitle)
                                .foregroundStyle(.orange)
                            Text(error)
                                .font(.subheadline)
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 24)
                            if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                                Button("Open iPhone Settings") {
                                    UIApplication.shared.open(settingsURL)
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(.teal)
                            }
                        }
                        .padding()
                        .background(Color.black.opacity(0.75))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .padding()
                    }
                }
            }
            .ignoresSafeArea()
        }
    }

    private var overlayHUD: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                statusBadge
                Spacer()
                telemetryChip(title: "Score", value: "\(Int(analyzer.currentScore))%")
                telemetryChip(title: "Reps", value: "\(analyzer.completedReps)/\(selectedExercise.recommendedReps)")
                telemetryChip(title: "Time", value: formatDuration(elapsedSeconds))
            }
            .padding(.horizontal)
            .padding(.top, 8)

            if isSessionActive && analyzer.holdProgress > 0 {
                VStack(spacing: 4) {
                    ProgressView(value: analyzer.holdProgress)
                        .tint(.green)
                    Text("Hold neutral alignment...")
                        .font(.caption2.bold())
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 24)
            }

            Spacer()

            VStack(spacing: 10) {
                HStack(alignment: .center, spacing: 10) {
                    Image(systemName: statusIcon)
                        .font(.title3)
                        .foregroundStyle(statusColor)
                    Text(analyzer.liveFeedback)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                }
                .padding()
                .background(.ultraThinMaterial.opacity(0.95))
                .background(Color.black.opacity(0.55))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                HStack(spacing: 12) {
                    Toggle("Demo", isOn: $isDemoMode)
                        .toggleStyle(.button)
                        .tint(.cyan)
                        .onChange(of: isDemoMode) { _, demoOn in
                            if demoOn {
                                cameraManager.stopSession()
                                if isSessionActive {
                                    analyzer.startDemoSimulation()
                                }
                            } else {
                                analyzer.stopDemoSimulation()
                                cameraManager.requestAccessAndStart()
                            }
                        }

                    if !isSessionActive {
                        Button {
                            startTracking()
                        } label: {
                            Label("Start Live Coaching", systemImage: "play.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.teal)
                    } else {
                        Button {
                            stopTracking(stopCamera: false)
                            showFinishSheet = true
                        } label: {
                            Label("Finish & Log Session", systemImage: "checkmark.circle.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.green)
                    }
                }
            }
            .padding()
        }
    }

    private var statusBadge: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(statusColor)
                .frame(width: 9, height: 9)
            Text(analyzer.status.rawValue)
                .font(.caption.bold())
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(Color.black.opacity(0.65))
        .clipShape(Capsule())
    }

    private func telemetryChip(title: String, value: String) -> some View {
        VStack(spacing: 1) {
            Text(value)
                .font(.caption.bold())
                .foregroundStyle(.white)
            Text(title)
                .font(.system(size: 9))
                .foregroundStyle(.white.opacity(0.75))
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(Color.black.opacity(0.6))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var statusColor: Color {
        switch analyzer.status {
        case .aligned: return .green
        case .adjust: return .orange
        case .caution: return .red
        case .searching: return .cyan
        }
    }

    private var statusIcon: String {
        switch analyzer.status {
        case .aligned: return "checkmark.circle.fill"
        case .adjust: return "arrow.up.and.down.circle.fill"
        case .caution: return "exclamationmark.triangle.fill"
        case .searching: return "viewfinder"
        }
    }

    private func startTracking() {
        analyzer.configure(for: selectedExercise)
        sessionStartDate = Date()
        elapsedSeconds = 0
        isSessionActive = true

        if isDemoMode {
            analyzer.startDemoSimulation()
        } else {
            cameraManager.requestAccessAndStart()
        }

        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            elapsedSeconds = Int(Date().timeIntervalSince(sessionStartDate))
        }
    }

    private func stopTracking(stopCamera: Bool) {
        isSessionActive = false
        timer?.invalidate()
        timer = nil
        if stopCamera {
            cameraManager.stopSession()
        }
        analyzer.stopDemoSimulation()
        speechCoach.stop()
    }

    private var finishSessionSheet: some View {
        NavigationStack {
            Form {
                Section("Session Summary") {
                    LabeledContent("Exercise", value: selectedExercise.name)
                    LabeledContent("Completed Reps", value: "\(analyzer.completedReps) / \(selectedExercise.recommendedReps)")
                    LabeledContent("Avg Posture Accuracy", value: "\(Int(analyzer.averageSessionScore))%")
                    LabeledContent("Duration", value: formatDuration(elapsedSeconds))
                }

                Section("Pain Check (0 = None, 10 = Severe)") {
                    VStack(alignment: .leading) {
                        HStack {
                            Text("Pain Before Exercise")
                            Spacer()
                            Text("\(Int(painBefore)) / 10").bold()
                        }
                        Slider(value: $painBefore, in: 0...10, step: 1)
                    }
                    VStack(alignment: .leading) {
                        HStack {
                            Text("Pain After Exercise")
                            Spacer()
                            Text("\(Int(painAfter)) / 10").bold()
                        }
                        Slider(value: $painAfter, in: 0...10, step: 1)
                    }
                }

                Section("Notes for Your Physiotherapist") {
                    TextField("e.g., Felt stable on left side, slight tightness on rep 5", text: $sessionNotes, axis: .vertical)
                        .lineLimit(3...5)
                }
            }
            .navigationTitle("Save Session")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Discard") {
                        showFinishSheet = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let session = RehabSession(
                            date: Date(),
                            exerciseName: selectedExercise.name,
                            postureProfile: selectedExercise.postureProfile,
                            completedReps: analyzer.completedReps,
                            targetReps: selectedExercise.recommendedReps,
                            durationSeconds: max(1, elapsedSeconds),
                            averagePostureScore: analyzer.averageSessionScore,
                            painBefore: Int(painBefore),
                            painAfter: Int(painAfter),
                            notes: sessionNotes,
                            keyCorrections: analyzer.recordedCorrections
                        )
                        dataStore.addSession(session)
                        sessionNotes = ""
                        showFinishSheet = false
                    }
                }
            }
        }
    }

    private func formatDuration(_ seconds: Int) -> String {
        let mins = seconds / 60
        let secs = seconds % 60
        return String(format: "%d:%02d", mins, secs)
    }
}
