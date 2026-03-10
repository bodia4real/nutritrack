import SwiftUI

struct AppView: View {
    @Environment(AuthViewModel.self) private var authVM
    @State private var selectedTab: AppTab = .dashboard

    var body: some View {
        Group {
            if authVM.isLoading {
                splashScreen
            } else if !authVM.isAuthenticated {
                LoginView()
            } else if authVM.needsOnboarding {
                OnboardingFlow()
            } else {
                mainTabView
            }
        }
        .animation(.easeInOut(duration: 0.3), value: authVM.isAuthenticated)
        .animation(.easeInOut(duration: 0.3), value: authVM.needsOnboarding)
        .task {
            await authVM.checkAuth()
        }
    }

    private var splashScreen: some View {
        VStack(spacing: 20) {
            Image(systemName: "leaf.circle.fill")
                .font(.system(size: 80))
                .foregroundStyle(.green.gradient)
                .symbolEffect(.pulse)

            Text("NutriTrack")
                .font(.largeTitle.bold())

            ProgressView()
                .tint(.green)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
    }

    private var mainTabView: some View {
        TabView(selection: $selectedTab) {
            Tab("Dashboard", systemImage: "chart.pie.fill", value: .dashboard) {
                DashboardView()
            }

            Tab("Search", systemImage: "magnifyingglass", value: .search) {
                FoodSearchView(mealSlot: .breakfast, date: .now) {}
            }

            Tab("History", systemImage: "calendar", value: .history) {
                HistoryView()
            }

            Tab("Workout", systemImage: "dumbbell.fill", value: .workout) {
                NavigationStack {
                    WorkoutTabView()
                }
            }

            Tab("Settings", systemImage: "gearshape.fill", value: .settings) {
                NavigationStack {
                    SettingsView()
                }
            }
        }
        .tint(.green)
    }
}

enum AppTab: Hashable {
    case dashboard, search, history, workout, settings
}

#Preview("Authenticated") {
    let vm = AuthViewModel()
    AppView()
        .environment(vm)
}

#Preview("Login") {
    AppView()
        .environment(AuthViewModel())
}
