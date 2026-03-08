import SwiftUI

struct EditProfileView: View {
    @Environment(AuthViewModel.self) private var authVM
    @Environment(\.dismiss) private var dismiss

    @State private var name: String = ""
    @State private var age: String = ""
    @State private var weight: String = ""
    @State private var height: String = ""
    @State private var activityLevel: ActivityLevel = .moderatelyActive
    @State private var isSaving = false
    @State private var showSuccess = false

    var body: some View {
        Form {
            Section("Personal Info") {
                TextField("Name", text: $name)
                    .textContentType(.name)

                HStack {
                    Text("Age")
                    Spacer()
                    TextField("25", text: $age)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 80)
                    Text("years")
                        .foregroundStyle(.secondary)
                }
            }

            Section("Body Measurements") {
                HStack {
                    Text("Weight")
                    Spacer()
                    TextField("70", text: $weight)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 80)
                    Text("kg")
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Text("Height")
                    Spacer()
                    TextField("170", text: $height)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 80)
                    Text("cm")
                        .foregroundStyle(.secondary)
                }
            }

            Section("Activity Level") {
                Picker("Activity Level", selection: $activityLevel) {
                    ForEach(ActivityLevel.allCases, id: \.self) { level in
                        VStack(alignment: .leading) {
                            Text(level.displayName)
                        }
                        .tag(level)
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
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
                    }
                }
                .disabled(isSaving)
            }
        }
        .onAppear {
            name = authVM.currentUser?.name ?? ""
        }
        .overlay {
            if showSuccess {
                VStack {
                    Spacer()
                    Label("Profile Updated", systemImage: "checkmark.circle.fill")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(.green, in: .capsule)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    Spacer().frame(height: 40)
                }
                .animation(.spring(duration: 0.4), value: showSuccess)
            }
        }
    }

    private func saveProfile() async {
        isSaving = true

        let body: [String: Any] = [
            "name": name,
            "age": Int(age) ?? 0,
            "weight": Double(weight) ?? 0,
            "height": Double(height) ?? 0,
            "activityLevel": activityLevel.rawValue
        ]

        do {
            let jsonData = try JSONSerialization.data(withJSONObject: body)
            guard let jsonString = String(data: jsonData, encoding: .utf8) else { return }

            struct ProfileUpdate: Encodable {
                let name: String
                let age: Int
                let weight: Double
                let height: Double
                let activityLevel: String
            }

            let update = ProfileUpdate(
                name: name,
                age: Int(age) ?? 0,
                weight: Double(weight) ?? 0,
                height: Double(height) ?? 0,
                activityLevel: activityLevel.rawValue
            )

            let _: APIResponse<User> = try await NetworkManager.shared.request(
                endpoint: AppConfig.Endpoints.profile,
                method: .PUT,
                body: update
            )

            showSuccess = true
            try? await Task.sleep(for: .seconds(2))
            showSuccess = false
        } catch {
            // Handle error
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
