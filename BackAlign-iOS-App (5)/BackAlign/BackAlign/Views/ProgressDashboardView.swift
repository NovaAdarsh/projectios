import SwiftUI
import Charts

struct ProgressDashboardView: View {
    @EnvironmentObject var dataStore: DataStore

    private var chronologicalSessions: [RehabSession] {
        dataStore.sessions.sorted { $0.date < $1.date }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    summaryCardsRow
                    postureAccuracyChart
                    painTrendChart
                    achievementsSection
                    sessionHistorySection
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Progress")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Load Demo Rehab History") {
                            dataStore.loadDemoHistory()
                        }
                        Button("Clear All Data", role: .destructive) {
                            dataStore.clearAllData()
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
    }

    private var summaryCardsRow: some View {
        HStack(spacing: 12) {
            metricTile(
                title: "Streak",
                value: "\(dataStore.currentStreakDays)d",
                icon: "flame.fill",
                color: .orange
            )
            metricTile(
                title: "Avg Form",
                value: dataStore.sessions.isEmpty ? "—" : "\(Int(dataStore.averagePostureAccuracy))%",
                icon: "checkmark.shield.fill",
                color: .teal
            )
            metricTile(
                title: "Sessions",
                value: "\(dataStore.sessions.count)",
                icon: "figure.walk",
                color: .blue
            )
        }
    }

    private func metricTile(title: String, value: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon)
                .foregroundStyle(color)
            Text(value)
                .font(.title2.bold())
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var postureAccuracyChart: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Posture Accuracy Trend")
                .font(.headline)

            if chronologicalSessions.isEmpty {
                emptyChartPlaceholder("Complete a guided exercise (or tap ••• to load demo data) to view your alignment trend.")
            } else {
                Chart(chronologicalSessions) { session in
                    AreaMark(
                        x: .value("Date", session.date, unit: .day),
                        y: .value("Posture %", session.averagePostureScore)
                    )
                    .foregroundStyle(Color.teal.opacity(0.18))

                    LineMark(
                        x: .value("Date", session.date, unit: .day),
                        y: .value("Posture %", session.averagePostureScore)
                    )
                    .foregroundStyle(.teal)
                    .symbol(Circle())
                }
                .chartYScale(domain: 0...100)
                .frame(height: 190)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var painTrendChart: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Pain Level After Exercise (0–10)")
                .font(.headline)

            if chronologicalSessions.isEmpty {
                emptyChartPlaceholder("Your pre/post-exercise pain trajectory will appear here.")
            } else {
                Chart(chronologicalSessions) { session in
                    BarMark(
                        x: .value("Date", session.date, unit: .day),
                        y: .value("Pain After", session.painAfter)
                    )
                    .foregroundStyle(session.painAfter <= 3 ? Color.green.opacity(0.75) : Color.orange.opacity(0.8))
                    .cornerRadius(6)
                }
                .chartYScale(domain: 0...10)
                .frame(height: 170)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var achievementsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Milestones & Motivation")
                .font(.headline)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(dataStore.achievements) { badge in
                    VStack(alignment: .leading, spacing: 6) {
                        Image(systemName: badge.systemImage)
                            .font(.title2)
                            .foregroundStyle(badge.isUnlocked ? .teal : .gray.opacity(0.45))
                        Text(badge.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(badge.isUnlocked ? .primary : .secondary)
                        Text(badge.subtitle)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .opacity(badge.isUnlocked ? 1.0 : 0.65)
                }
            }
        }
    }

    private var sessionHistorySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Recent Sessions")
                .font(.headline)

            if dataStore.sessions.isEmpty {
                emptyChartPlaceholder("No sessions logged yet.")
            } else {
                ForEach(dataStore.sessions) { session in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(session.exerciseName)
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Text("\(Int(session.averagePostureScore))% form")
                                .font(.caption.bold())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.teal.opacity(0.15))
                                .foregroundStyle(.teal)
                                .clipShape(Capsule())
                        }
                        HStack(spacing: 12) {
                            Text(session.date, style: .date)
                            Text("•")
                            Text("\(session.completedReps)/\(session.targetReps) reps")
                            Text("•")
                            Text("Pain \(session.painBefore)→\(session.painAfter)")
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)

                        if !session.notes.isEmpty {
                            Text(session.notes)
                                .font(.caption)
                                .foregroundStyle(.primary)
                        }
                    }
                    .padding()
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }
        }
    }

    private func emptyChartPlaceholder(_ message: String) -> some View {
        Text(message)
            .font(.caption)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 16)
    }
}
