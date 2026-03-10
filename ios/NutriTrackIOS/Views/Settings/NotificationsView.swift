import SwiftUI
import UserNotifications

struct NotificationsView: View {
    @State private var mealReminders = true
    @State private var breakfastTime = DateComponents(hour: 8, minute: 0)
    @State private var lunchTime = DateComponents(hour: 12, minute: 30)
    @State private var dinnerTime = DateComponents(hour: 18, minute: 30)
    @State private var waterReminders = false
    @State private var coachInsights = true
    @State private var weeklyReport = true
    @State private var notificationsAllowed = false

    var body: some View {
        List {
            if !notificationsAllowed {
                Section {
                    VStack(spacing: 12) {
                        Image(systemName: "bell.slash")
                            .font(.system(size: 36))
                            .foregroundStyle(.orange)

                        Text("Notifications Disabled")
                            .font(.headline)

                        Text("Enable notifications in Settings to receive meal reminders and coaching insights.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)

                        Button("Open Settings") {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.green)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
            }

            Section("Meal Reminders") {
                Toggle(isOn: $mealReminders) {
                    Label("Meal Logging Reminders", systemImage: "fork.knife")
                }
                .tint(.green)

                if mealReminders {
                    timeRow(label: "Breakfast", icon: "sunrise", time: breakfastTime)
                    timeRow(label: "Lunch", icon: "sun.max", time: lunchTime)
                    timeRow(label: "Dinner", icon: "moon.stars", time: dinnerTime)
                }
            }

            Section("Hydration") {
                Toggle(isOn: $waterReminders) {
                    Label("Water Reminders", systemImage: "drop")
                }
                .tint(.blue)
            }

            Section("Insights") {
                Toggle(isOn: $coachInsights) {
                    Label("Daily Coach Tips", systemImage: "brain.head.profile")
                }
                .tint(.green)

                Toggle(isOn: $weeklyReport) {
                    Label("Weekly Summary", systemImage: "chart.bar")
                }
                .tint(.green)
            }
        }
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.inline)
        .task { await checkPermission() }
    }

    private func timeRow(label: String, icon: String, time: DateComponents) -> some View {
        HStack {
            Label(label, systemImage: icon)
                .foregroundStyle(.secondary)
            Spacer()
            Text(formatTime(time))
                .foregroundStyle(.primary)
                .font(.subheadline.monospacedDigit())
        }
    }

    private func formatTime(_ time: DateComponents) -> String {
        let h = time.hour ?? 0
        let m = time.minute ?? 0
        return String(format: "%d:%02d", h, m)
    }

    private func checkPermission() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        notificationsAllowed = settings.authorizationStatus == .authorized
    }
}
