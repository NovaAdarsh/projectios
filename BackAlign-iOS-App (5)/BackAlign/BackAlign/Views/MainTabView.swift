import SwiftUI

struct MainTabView: View {
    @State private var selectedTab: Int = 0
    @State private var activeCoachExercise: Exercise = Exercise.prescribedLibrary[0]

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView(onStartExercise: { exercise in
                activeCoachExercise = exercise
                selectedTab = 1
            })
            .tabItem {
                Label("Today", systemImage: "heart.text.square.fill")
            }
            .tag(0)

            PostureCoachView(selectedExercise: $activeCoachExercise)
                .tabItem {
                    Label("Posture Coach", systemImage: "figure.stand.line.dotted.figure.stand")
                }
                .tag(1)

            ProgressDashboardView()
                .tabItem {
                    Label("Progress", systemImage: "chart.xyaxis.line")
                }
                .tag(2)

            RemindersView()
                .tabItem {
                    Label("Reminders", systemImage: "bell.badge.fill")
                }
                .tag(3)

            DoctorShareView()
                .tabItem {
                    Label("Doctor Share", systemImage: "doc.text.magnifyingglass")
                }
                .tag(4)
        }
    }
}
