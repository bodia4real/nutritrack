import SwiftUI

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
