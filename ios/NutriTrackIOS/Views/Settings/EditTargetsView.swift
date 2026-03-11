import SwiftUI

struct EditTargetsView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var calories: Int = 2000
    @State private var protein: Int = 150
    @State private var carbs: Int = 200
    @State private var fat: Int = 67
    @State private var isSaving = false
    @State private var isLoading = true
    @State private var showSuccess = false

    private var totalMacroCalories: Int {
        (protein * 4) + (carbs * 4) + (fat * 9)
    }

    private var calorieBalance: Int {
        calories - totalMacroCalories
    }

    var body: some View {
        Form {
            Section {
                calorieRow
            } header: {
                Text("Daily Calorie Target")
            } footer: {
                if abs(calorieBalance) > 50 {
                    Label(
                        "Macro totals (\(totalMacroCalories) kcal) differ from calorie target by \(abs(calorieBalance)) kcal",
                        systemImage: "exclamationmark.triangle"
                    )
                    .font(.caption)
                    .foregroundStyle(.orange)
                }
            }

            Section("Macro Targets") {
                macroRow(label: "Protein", value: $protein, step: 5, color: .blue, caloriesPerGram: 4)
                macroRow(label: "Carbs", value: $carbs, step: 5, color: .orange, caloriesPerGram: 4)
                macroRow(label: "Fat", value: $fat, step: 5, color: .purple, caloriesPerGram: 9)
            }

            Section("Macro Split") {
                macroSplitChart
            }
        }
        .navigationTitle("Edit Targets")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await saveTargets() }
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
        .task {
            await loadTargets()
        }
        .overlay {
            if showSuccess {
                VStack {
                    Spacer()
                    Label("Targets Updated", systemImage: "checkmark.circle.fill")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(.green, in: .capsule)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    Spacer().frame(height: 40)
                }
            }
        }
    }

    private var calorieRow: some View {
        HStack {
            Label("Calories", systemImage: "flame.fill")
                .foregroundStyle(.orange)

            Spacer()

            HStack(spacing: 12) {
                Button { calories = max(1000, calories - 50) } label: {
                    Image(systemName: "minus.circle.fill")
                        .foregroundStyle(.secondary)
                }

                Text("\(calories)")
                    .font(.headline.monospacedDigit())
                    .frame(minWidth: 60)

                Button { calories += 50 } label: {
                    Image(systemName: "plus.circle.fill")
                        .foregroundStyle(.green)
                }
            }
        }
    }

    private func macroRow(label: String, value: Binding<Int>, step: Int, color: Color, caloriesPerGram: Int) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.subheadline)

                Text("\(value.wrappedValue * caloriesPerGram) kcal")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            HStack(spacing: 12) {
                Button { value.wrappedValue = max(0, value.wrappedValue - step) } label: {
                    Image(systemName: "minus.circle.fill")
                        .foregroundStyle(.secondary)
                }

                Text("\(value.wrappedValue)g")
                    .font(.headline.monospacedDigit())
                    .frame(minWidth: 60)

                Button { value.wrappedValue += step } label: {
                    Image(systemName: "plus.circle.fill")
                        .foregroundStyle(color)
                }
            }
        }
    }

    private var macroSplitChart: some View {
        let total = Double(totalMacroCalories)
        let pPct = total > 0 ? Double(protein * 4) / total * 100 : 0
        let cPct = total > 0 ? Double(carbs * 4) / total * 100 : 0
        let fPct = total > 0 ? Double(fat * 9) / total * 100 : 0

        return VStack(spacing: 12) {
            GeometryReader { geo in
                HStack(spacing: 2) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(.blue)
                        .frame(width: geo.size.width * pPct / 100)

                    RoundedRectangle(cornerRadius: 4)
                        .fill(.orange)
                        .frame(width: geo.size.width * cPct / 100)

                    RoundedRectangle(cornerRadius: 4)
                        .fill(.purple)
                        .frame(width: geo.size.width * fPct / 100)
                }
            }
            .frame(height: 12)

            HStack(spacing: 16) {
                MacroLabel(name: "Protein", percent: Int(pPct), color: .blue)
                MacroLabel(name: "Carbs", percent: Int(cPct), color: .orange)
                MacroLabel(name: "Fat", percent: Int(fPct), color: .purple)
            }
        }
    }

    private func loadTargets() async {
        do {
            let response: APIResponse<Targets> = try await NetworkManager.shared.request(
                endpoint: AppConfig.Endpoints.targets
            )
            if let t = response.data {
                calories = t.calories
                protein = t.protein
                carbs = t.carbs
                fat = t.fat
            }
        } catch {
            // Use defaults
        }
        isLoading = false
    }

    private func saveTargets() async {
        isSaving = true

        let targets = Targets(calories: calories, protein: protein, carbs: carbs, fat: fat)

        do {
            let _: APIResponse<Targets> = try await NetworkManager.shared.request(
                endpoint: AppConfig.Endpoints.targets,
                method: .PUT,
                body: targets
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

private struct MacroLabel: View {
    let name: String
    let percent: Int
    let color: Color

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)

            Text("\(name) \(percent)%")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    NavigationStack {
        EditTargetsView()
    }
}
