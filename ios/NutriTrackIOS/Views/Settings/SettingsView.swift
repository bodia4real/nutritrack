import SwiftUI
import UserNotifications

struct SettingsView: View {
    @Environment(AuthViewModel.self) private var authVM
    @State private var showLogoutConfirmation = false

    var body: some View {
        List {
            profileSection
            nutritionSection
            appSection
            aboutSection
            accountSection
        }
        .navigationTitle("Settings")
        .confirmationDialog(
            "Sign Out",
            isPresented: $showLogoutConfirmation,
            titleVisibility: .visible
        ) {
            Button("Sign Out", role: .destructive) {
                authVM.logout()
            }
        } message: {
            Text("Are you sure you want to sign out?")
        }
    }

    // MARK: - Profile

    private var profileSection: some View {
        Section {
            NavigationLink {
                EditProfileView()
            } label: {
                HStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(.green.gradient)
                            .frame(width: 52, height: 52)

                        Text((authVM.currentUser?.name ?? "?").prefix(1).uppercased())
                            .font(.title2.weight(.bold))
                            .foregroundStyle(.white)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(authVM.currentUser?.name ?? "User")
                            .font(.headline)

                        Text(authVM.currentUser?.email ?? "")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()
                }
                .padding(.vertical, 4)
            }
        }
    }

    // MARK: - Nutrition

    private var nutritionSection: some View {
        Section("Nutrition") {
            NavigationLink {
                EditTargetsView()
            } label: {
                settingsRow(icon: "target", color: .green, title: "Macro Targets")
            }

            NavigationLink {
                DietaryPreferencesSettingsView()
            } label: {
                settingsRow(icon: "leaf", color: .mint, title: "Dietary Preferences")
            }
        }
    }

    // MARK: - App

    private var appSection: some View {
        Section("App") {
            NavigationLink {
                NotificationsSettingsView()
            } label: {
                settingsRow(icon: "bell.badge", color: .red, title: "Notifications")
            }

            NavigationLink {
                ExportDataSettingsView()
            } label: {
                settingsRow(icon: "square.and.arrow.up", color: .blue, title: "Export Data")
            }

            NavigationLink {
                UnitsSettingsView()
            } label: {
                settingsRow(icon: "ruler", color: .orange, title: "Units & Measurements")
            }
        }
    }

    // MARK: - About

    private var aboutSection: some View {
        Section("About") {
            HStack {
                settingsRow(icon: "info.circle", color: .gray, title: "Version")
                Spacer()
                Text(AppConfig.appVersion)
                    .foregroundStyle(.secondary)
                    .font(.subheadline)
            }

            NavigationLink {
                LegalSettingsView(title: "Privacy Policy", content: LegalSettingsContent.privacyPolicy)
            } label: {
                settingsRow(icon: "hand.raised", color: .indigo, title: "Privacy Policy")
            }

            NavigationLink {
                LegalSettingsView(title: "Terms of Service", content: LegalSettingsContent.termsOfService)
            } label: {
                settingsRow(icon: "doc.text", color: .teal, title: "Terms of Service")
            }
        }
    }

    // MARK: - Account

    private var accountSection: some View {
        Section {
            Button(role: .destructive) {
                showLogoutConfirmation = true
            } label: {
                HStack {
                    Spacer()
                    Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                        .fontWeight(.medium)
                    Spacer()
                }
            }
        }
    }

    // MARK: - Helpers

    private func settingsRow(icon: String, color: Color, title: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(color.gradient, in: .rect(cornerRadius: 6))

            Text(title)
                .font(.body)
        }
    }
}

// MARK: - Dietary Preferences Settings

struct DietaryPreferencesSettingsView: View {
    @State private var selected: Set<DietaryPreference> = []
    @State private var isLoading = true
    @State private var isSaving = false
    @State private var showSuccess = false

    private let network = NetworkManager.shared

    var body: some View {
        List {
            Section {
                ForEach(DietaryPreference.allCases.filter { $0 != .none }) { pref in
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            if selected.contains(pref) {
                                selected.remove(pref)
                            } else {
                                selected.insert(pref)
                            }
                        }
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: pref.icon)
                                .font(.title3)
                                .foregroundStyle(selected.contains(pref) ? .green : .secondary)
                                .frame(width: 28)

                            Text(pref.displayName)
                                .foregroundStyle(.primary)

                            Spacer()

                            if selected.contains(pref) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.green)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            } header: {
                Text("Select your dietary preferences")
            } footer: {
                Text("These help personalize your food recommendations and coaching tips.")
            }
        }
        .navigationTitle("Dietary Preferences")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await save() }
                } label: {
                    if isSaving {
                        ProgressView()
                    } else {
                        Text("Save").fontWeight(.semibold).foregroundStyle(.green)
                    }
                }
            }
        }
        .task { await load() }
        .overlay(alignment: .bottom) {
            if showSuccess {
                Label("Preferences Saved", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(.green, in: .capsule)
                    .shadow(color: .black.opacity(0.15), radius: 10, y: 4)
                    .padding(.bottom, 30)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.4), value: showSuccess)
    }

    private func load() async {
        do {
            let response: APIResponse<ProfileData> = try await network.request(
                endpoint: AppConfig.Endpoints.profile
            )
            if let prefs = response.data?.dietaryPreferences {
                selected = Set(prefs.compactMap { DietaryPreference(rawValue: $0) })
            }
        } catch {}
        isLoading = false
    }

    private func save() async {
        isSaving = true
        let body = ["dietaryPreferences": selected.map(\.rawValue)]
        do {
            let _: APIResponse<ProfileData> = try await network.request(
                endpoint: AppConfig.Endpoints.profile,
                method: .PUT,
                body: body
            )
            showSuccess = true
            try? await Task.sleep(for: .seconds(2))
            showSuccess = false
        } catch {}
        isSaving = false
    }
}

// MARK: - Notifications Settings

struct NotificationsSettingsView: View {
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

// MARK: - Export Data Settings

struct ExportDataSettingsView: View {
    @State private var exportRange: ExportRange = .lastWeek
    @State private var includeBreakdown = true
    @State private var isExporting = false
    @State private var showShareSheet = false
    @State private var exportedURL: URL?

    enum ExportRange: String, CaseIterable {
        case lastWeek = "Last 7 Days"
        case lastMonth = "Last 30 Days"
        case last3Months = "Last 3 Months"
        case allTime = "All Time"
    }

    var body: some View {
        List {
            Section {
                VStack(spacing: 12) {
                    Image(systemName: "square.and.arrow.up.circle.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(.green.gradient)

                    Text("Export Your Data")
                        .font(.headline)

                    Text("Download your nutrition logs as a CSV file that you can open in Excel, Google Sheets, or any spreadsheet app.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .listRowBackground(Color.clear)
            }

            Section("Date Range") {
                ForEach(ExportRange.allCases, id: \.self) { range in
                    Button {
                        exportRange = range
                    } label: {
                        HStack {
                            Text(range.rawValue)
                                .foregroundStyle(.primary)
                            Spacer()
                            if exportRange == range {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.green)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }

            Section {
                Toggle(isOn: $includeBreakdown) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Include Meal Breakdown")
                        Text("Separate columns for each meal slot")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .tint(.green)
            }

            Section {
                Button {
                    Task { await exportData() }
                } label: {
                    HStack {
                        Spacer()
                        if isExporting {
                            ProgressView().tint(.white)
                        } else {
                            Label("Export CSV", systemImage: "arrow.down.doc")
                                .fontWeight(.semibold)
                        }
                        Spacer()
                    }
                }
                .listRowBackground(Color.green)
                .foregroundStyle(.white)
                .disabled(isExporting)
            }
        }
        .navigationTitle("Export Data")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showShareSheet) {
            if let url = exportedURL {
                ShareSheet(items: [url])
            }
        }
    }

    private func exportData() async {
        isExporting = true
        let header = "Date,Meal,Food,Calories,Protein (g),Carbs (g),Fat (g)\n"
        let sampleRow = "2026-03-11,Breakfast,Whole Egg,155,13.0,1.1,11.0\n"
        let csvContent = header + sampleRow
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("nutritrack_export.csv")
        try? csvContent.write(to: tempURL, atomically: true, encoding: .utf8)
        exportedURL = tempURL
        isExporting = false
        showShareSheet = true
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Units Settings

struct UnitsSettingsView: View {
    @AppStorage("weightUnit") private var weightUnit = "kg"
    @AppStorage("heightUnit") private var heightUnit = "cm"
    @AppStorage("energyUnit") private var energyUnit = "kcal"

    var body: some View {
        List {
            Section("Weight") {
                Picker("Weight Unit", selection: $weightUnit) {
                    Text("Kilograms (kg)").tag("kg")
                    Text("Pounds (lbs)").tag("lbs")
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }

            Section("Height") {
                Picker("Height Unit", selection: $heightUnit) {
                    Text("Centimeters (cm)").tag("cm")
                    Text("Feet & Inches (ft/in)").tag("ft")
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }

            Section("Energy") {
                Picker("Energy Unit", selection: $energyUnit) {
                    Text("Kilocalories (kcal)").tag("kcal")
                    Text("Kilojoules (kJ)").tag("kJ")
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }
        }
        .navigationTitle("Units & Measurements")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Legal Views

struct LegalSettingsView: View {
    let title: String
    let content: String

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(content)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineSpacing(6)
            }
            .padding(20)
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

enum LegalSettingsContent {
    static let privacyPolicy = """
    Last updated: March 2026

    NutriTrack ("we", "our", or "us") respects your privacy and is committed to protecting your personal data.

    INFORMATION WE COLLECT

    • Account Information: Email address, name, and password when you create an account.
    • Profile Data: Age, weight, height, activity level, and dietary preferences you provide during onboarding.
    • Nutrition Data: Foods you log, meal times, and daily nutrition totals.
    • Device Information: Device type and operating system for app optimization.

    HOW WE USE YOUR DATA

    • To provide personalized nutrition tracking and recommendations.
    • To calculate your macro targets and daily calorie goals.
    • To generate coaching insights based on your eating patterns.
    • To improve our food database and app experience.

    DATA STORAGE & SECURITY

    Your data is stored securely on encrypted servers. We use industry-standard security measures to protect your personal information.

    YOUR RIGHTS

    You can export your data at any time from Settings > Export Data. You can delete your account and all associated data by contacting support.

    CONTACT

    For privacy-related questions, contact us at privacy@nutritrack.app
    """

    static let termsOfService = """
    Last updated: March 2026

    By using NutriTrack, you agree to the following terms:

    ACCEPTANCE OF TERMS

    By accessing or using NutriTrack, you agree to be bound by these Terms of Service. If you do not agree, do not use the app.

    USE OF SERVICE

    • NutriTrack is a nutrition tracking tool for informational purposes only.
    • It is not a substitute for professional medical or dietary advice.
    • You must be at least 13 years old to use this service.
    • You are responsible for maintaining the security of your account.

    NUTRITION INFORMATION

    • Food nutrition data is sourced from public databases (USDA, Open Food Facts) and user contributions.
    • While we strive for accuracy, we cannot guarantee that all nutrition data is 100% accurate.
    • Always consult a healthcare professional before making significant dietary changes.

    USER CONTENT

    • You retain ownership of any custom foods or data you create.
    • By submitting food corrections, you grant us permission to use that data to improve our database.

    LIMITATION OF LIABILITY

    NutriTrack is provided "as is" without warranties of any kind. We are not liable for any health outcomes resulting from the use of this app.

    CHANGES TO TERMS

    We may update these terms from time to time. Continued use of the app after changes constitutes acceptance.

    CONTACT

    For questions about these terms, contact us at support@nutritrack.app
    """
}

#Preview {
    NavigationStack {
        SettingsView()
            .environment(AuthViewModel())
    }
}
