import SwiftUI

struct ExerciseDetailView: View {
    let exercise: Exercise
    var onStartCameraCoach: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerCard
                cameraSetupCard
                instructionsSection
                safetySection
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            Button {
                onStartCameraCoach()
                dismiss()
            } label: {
                Label("Start Live Posture Coach", systemImage: "camera.viewfinder")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .tint(.teal)
            .padding()
            .background(.ultraThinMaterial)
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: exercise.systemImage)
                    .font(.largeTitle)
                    .foregroundStyle(.teal)
                Spacer()
                Text(exercise.difficulty)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.teal.opacity(0.15))
                    .foregroundStyle(.teal)
                    .clipShape(Capsule())
            }
            Text(exercise.subtitle)
                .font(.title3.weight(.semibold))
            Text("Target: \(exercise.targetArea)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack(spacing: 16) {
                Label("\(exercise.recommendedReps) Reps", systemImage: "repeat")
                Label("\(exercise.holdSeconds)s Hold", systemImage: "timer")
            }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.primary)
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var cameraSetupCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "iphone.rear.camera")
                .font(.title2)
                .foregroundStyle(.blue)
            VStack(alignment: .leading, spacing: 4) {
                Text("Camera Placement Tip")
                    .font(.subheadline.weight(.semibold))
                Text(exercise.cameraPlacementTip)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(Color.blue.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var instructionsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Step-by-Step Guidance")
                .font(.headline)
            ForEach(Array(exercise.instructions.enumerated()), id: \.offset) { idx, step in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(idx + 1)")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                        .frame(width: 22, height: 22)
                        .background(Color.teal)
                        .clipShape(Circle())
                    Text(step)
                        .font(.subheadline)
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var safetySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Physiotherapist Safety Cautions", systemImage: "exclamationmark.shield.fill")
                .font(.headline)
                .foregroundStyle(.orange)
            ForEach(exercise.safetyCautions, id: \.self) { caution in
                HStack(alignment: .top, spacing: 8) {
                    Text("•")
                        .foregroundStyle(.orange)
                    Text(caution)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .background(Color.orange.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
