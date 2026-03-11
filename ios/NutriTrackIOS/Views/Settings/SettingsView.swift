import SwiftUI

struct SettingsView: View {
    @Environment(AuthViewModel.self) private var authVM
    @State private var showLogoutConfirmation = false

    var body: some View {
        List {
            profileSection
            targetsSection
            appSection
            aboutSection
            logoutSection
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

    private var profileSection: some View {
        Section {
            NavigationLink {
                EditProfileView()
            } label: {
                HStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(.green.opacity(0.15))
                            .frame(width: 48, height: 48)

                        Text((authVM.currentUser?.name ?? "?").prefix(1).uppercased())
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.green)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(authVM.currentUser?.name ?? "User")
                            .font(.headline)

                        Text(authVM.currentUser?.email ?? "")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    private var targetsSection: some View {
        Section("Nutrition") {
            NavigationLink {
                EditTargetsView()
            } label: {
                Label("Macro Targets", systemImage: "target")
            }

            NavigationLink {
                // Dietary preferences editor
            } label: {
                Label("Dietary Preferences", systemImage: "leaf")
            }
        }
    }

    private var appSection: some View {
        Section("App") {
            NavigationLink {
                // Notification settings
            } label: {
                Label("Notifications", systemImage: "bell.badge")
            }

            NavigationLink {
                // Data export
            } label: {
                Label("Export Data", systemImage: "square.and.arrow.up")
            }

            NavigationLink {
                // Units preference
            } label: {
                Label("Units & Measurements", systemImage: "ruler")
            }
        }
    }

    private var aboutSection: some View {
        Section("About") {
            HStack {
                Label("Version", systemImage: "info.circle")
                Spacer()
                Text(AppConfig.appVersion)
                    .foregroundStyle(.secondary)
            }

            NavigationLink {
                // Privacy policy
            } label: {
                Label("Privacy Policy", systemImage: "hand.raised")
            }

            NavigationLink {
                // Terms of service
            } label: {
                Label("Terms of Service", systemImage: "doc.text")
            }
        }
    }

    private var logoutSection: some View {
        Section {
            Button(role: .destructive) {
                showLogoutConfirmation = true
            } label: {
                HStack {
                    Spacer()
                    Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                    Spacer()
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        SettingsView()
            .environment(AuthViewModel())
    }
}
