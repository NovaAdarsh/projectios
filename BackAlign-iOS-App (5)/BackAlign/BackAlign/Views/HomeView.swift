import SwiftUI

struct HomeView: View {
    @EnvironmentObject var dataStore: DataStore
    var onStartExercise: (Exercise) -> Void

    @State private var showPainCheckInSheet = false
    @State private var painLevel: Double = 3
    @State private var stiffnessLevel: Double = 4
    @State private var confidenceLevel: Int = 3

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    heroProgressCard
                    motivationBanner
                    painCheckInCard
                    prescribedExercisesSection
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("BackAlign")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showPainCheckInSheet = true
                    } label: {
                        Label("Check-In", systemImage: "waveform.path.ecg")
                    }
                }
            }
            .sheet(isPresented: $showPainCheckInSheet) {
                painCheckInSheet
            }
        }
    }

    private var heroProgressCard: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(Color.teal.opacity(0.2), lineWidth: 10)
                Circle()
                    .trim(
                        from: 0,
                        to: min(1.0, Double(dataStore.sessionsThisWeek) / Double(max(1, dataStore.profile.weeklySessionGoal)))
                    )
                    .stroke(Color.teal, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 2) {
                    Text("\(dataStore.sessionsThisWeek)/\(dataStore.profile.weeklySessionGoal)")
                        .font(.headline.bold())
                    Text("This week")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 82, height: 82)

            VStack(alignment: .leading, spacing: 6) {
                Text("Home Rehab Confidence")
                    .font(.headline)
                HStack(spacing: 12) {
                    Label("\(dataStore.currentStreakDays)d streak", systemImage: "flame.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.orange)

                    if dataStore.averagePostureAccuracy > 0 {
                        Label("\(Int(dataStore.averagePostureAccuracy))% form", systemImage: "checkmark.shield.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.teal)
                    }
                }
                Text("Real-time camera cues verify your spine alignment before each hold counts.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var motivationBanner: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "sparkles")
                .font(.title3)
                .foregroundStyle(.teal)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 4) {
                Text("Daily Coaching Note")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.teal)
                Text(dataStore.dailyMotivationQuote)
                    .font(.subheadline)
                    .foregroundStyle(.primary)
            }
            Spacer(minLength: 0)
        }
        .padding()
        .background(Color.teal.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var painCheckInCard: some View {
        Button {
            showPainCheckInSheet = true
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Daily Back Comfort Check-In")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    if let latest = dataStore.latestPainScore {
                        Text("Last logged pain: \(latest)/10 — tap to update today")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("Log pain, stiffness & confidence in 10 seconds")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Image(systemName: "plus.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.teal)
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var prescribedExercisesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Prescribed Home Exercises")
                .font(.title3.bold())

            ForEach(dataStore.exercises) { exercise in
                NavigationLink {
                    ExerciseDetailView(exercise: exercise, onStartCameraCoach: {
                        onStartExercise(exercise)
                    })
                } label: {
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color.teal.opacity(0.14))
                                .frame(width: 52, height: 52)
                            Image(systemName: exercise.systemImage)
                                .font(.title2)
                                .foregroundStyle(.teal)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(exercise.name)
                                .font(.headline)
                                .foregroundStyle(.primary)
                            Text(exercise.subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            HStack(spacing: 8) {
                                Text("\(exercise.recommendedReps) reps")
                                Text("•")
                                Text("\(exercise.holdSeconds)s hold")
                                Text("•")
                                Text(exercise.difficulty)
                            }
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.teal)
                        }

                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .padding()
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var painCheckInSheet: some View {
        NavigationStack {
            Form {
                Section("How does your back feel right now?") {
                    VStack(alignment: .leading) {
                        HStack {
                            Text("Pain Level")
                            Spacer()
                            Text("\(Int(painLevel)) / 10")
                                .fontWeight(.semibold)
                                .foregroundStyle(painLevel >= 7 ? .red : (painLevel >= 4 ? .orange : .teal))
                        }
                        Slider(value: $painLevel, in: 0...10, step: 1)
                    }

                    VStack(alignment: .leading) {
                        HStack {
                            Text("Morning / Current Stiffness")
                            Spacer()
                            Text("\(Int(stiffnessLevel)) / 10")
                                .fontWeight(.semibold)
                        }
                        Slider(value: $stiffnessLevel, in: 0...10, step: 1)
                    }
                }

                Section("Confidence performing home exercises") {
                    Picker("Confidence", selection: $confidenceLevel) {
                        Text("1 — Very Unsure").tag(1)
                        Text("2 — Slightly Unsure").tag(2)
                        Text("3 — Neutral").tag(3)
                        Text("4 — Confident").tag(4)
                        Text("5 — Very Confident").tag(5)
                    }
                    .pickerStyle(.menu)
                }

                if painLevel >= 8 {
                    Section {
                        Label(
                            "High pain logged. Consider resting and contacting your physiotherapist before exercising today.",
                            systemImage: "exclamationmark.triangle.fill"
                        )
                        .font(.footnote)
                        .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Back Check-In")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showPainCheckInSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        dataStore.addPainCheckIn(
                            DailyPainCheckIn(
                                painLevel: Int(painLevel),
                                stiffnessLevel: Int(stiffnessLevel),
                                confidenceLevel: confidenceLevel
                            )
                        )
                        showPainCheckInSheet = false
                    }
                }
            }
        }
    }
}
