import SwiftUI

struct ProfileData: Codable {
    let name: String
    let age: Int
    let weight: Double
    let height: Double
    let activityLevel: String
    let goal: String
    let gender: String?
    let dietaryPreferences: [String]?
}

struct EditProfileView: View {
    @Environment(AuthViewModel.self) private var authVM
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var age = ""
    @State private var weight = ""
    @State private var height = ""
    @State private var activityLevel: ActivityLevel = .moderatelyActive
    @State private var goal: FitnessGoal = .loseWeight
    @State private var isSaving = false
    @State private var isLoading = true
    @State private var showSuccess = false
    @State private var errorMessage: String?

    private let network = NetworkManager.shared

    var body: some View {
        Group {
            if isLoading {
                ProgressView("Loading profile...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Form {
                    Section("Personal Info") {
                        HStack {
                            Label("Name", systemImage: "person")
                                .foregroundStyle(.primary)
                            Spacer()
                            TextField("Your name", text: $name)
                                .textContentType(.name)
                                .multilineTextAlignment(.trailing)
                        }

                        HStack {
                            Label("Age", systemImage: "calendar")
                                .foregroundStyle(.primary)
                            Spacer()
                            TextField("25", text: $age)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 60)
                            Text("years")
                                .foregroundStyle(.secondary)
                                .font(.subheadline)
                        }
                    }

                    Section("Body Measurements") {
                        HStack {
                            Label("Weight", systemImage: "scalemass")
                                .foregroundStyle(.primary)
                            Spacer()
                            TextField("70", text: $weight)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 60)
                            Text("kg")
                                .foregroundStyle(.secondary)
                                .font(.subheadline)
                        }

                        HStack {
                            Label("Height", systemImage: "ruler")
                                .foregroundStyle(.primary)
                            Spacer()
                            TextField("170", text: $height)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 60)
                            Text("cm")
                                .foregroundStyle(.secondary)
                                .font(.subheadline)
                        }
                    }

                    Section("Fitness Goal") {
                        Picker("Goal", selection: $goal) {
                            Text("Lose Weight").tag(FitnessGoal.loseWeight)
                            Text("Build Muscle").tag(FitnessGoal.buildMuscle)
                        }
                        .pickerStyle(.segmented)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                    }

                    Section("Activity Level") {
                        ForEach(ActivityLevel.allCases, id: \.self) { level in
                            Button {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    activityLevel = level
                                }
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(level.displayName)
                                            .font(.subheadline.weight(.medium))
                                            .foregroundStyle(.primary)
                                        Text(level.description)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if activityLevel == level {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(.green)
                                            .font(.title3)
                                    }
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if let error = errorMessage {
                        Section {
                            Label(error, systemImage: "exclamationmark.triangle")
                                .foregroundStyle(.red)
                                .font(.caption)
                        }
                    }
                }
            }
        }
        .navigationTitle("Edit Profile")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await saveProfile() }
                } label: {
                    if isSaving {
                        ProgressView()
                    } else {
                        Text("Save")
                            .fontWeight(.semibold)
                            .foregroundStyle(.green)
                    }
                }
                .disabled(isSaving || isLoading)
            }
        }
        .task { await loadProfile() }
        .overlay(alignment: .bottom) {
            if showSuccess {
                Label("Profile Updated", systemImage: "checkmark.circle.fill")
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

    private func loadProfile() async {
        do {
            let response: APIResponse<ProfileData> = try await network.request(
                endpoint: AppConfig.Endpoints.profile
            )
            if let p = response.data {
                name = p.name
                age = p.age > 0 ? "\(p.age)" : ""
                weight = p.weight > 0 ? String(format: "%.0f", p.weight) : ""
                height = p.height > 0 ? String(format: "%.0f", p.height) : ""
                activityLevel = ActivityLevel(rawValue: p.activityLevel) ?? .moderatelyActive
                goal = FitnessGoal(rawValue: p.goal) ?? .loseWeight
            }
        } catch {
            name = authVM.currentUser?.name ?? ""
        }
        isLoading = false
    }

    private func saveProfile() async {
        isSaving = true
        errorMessage = nil

        struct ProfileUpdate: Encodable {
            let name: String
            let age: Int
            let weight: Double
            let height: Double
            let activityLevel: String
            let goal: String
        }

        let update = ProfileUpdate(
            name: name,
            age: Int(age) ?? 0,
            weight: Double(weight) ?? 0,
            height: Double(height) ?? 0,
            activityLevel: activityLevel.rawValue,
            goal: goal.rawValue
        )

        do {
            let _: APIResponse<ProfileData> = try await network.request(
                endpoint: AppConfig.Endpoints.profile,
                method: .PUT,
                body: update
            )
            showSuccess = true
            try? await Task.sleep(for: .seconds(2))
            showSuccess = false
            await authVM.checkAuth()
        } catch {
            errorMessage = error.localizedDescription
        }

        isSaving = false
    }
}

#Preview {
    NavigationStack {
        EditProfileView()
            .environment(AuthViewModel())
    }
}
