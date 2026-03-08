import SwiftUI

struct CreateFoodView: View {
    let mealSlot: MealSlotType
    let date: Date
    let onCreated: (Food) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var brand = ""
    @State private var calories = ""
    @State private var protein = ""
    @State private var carbs = ""
    @State private var fat = ""
    @State private var fiber = ""
    @State private var sugar = ""
    @State private var servingSize = "100"
    @State private var isSubmitting = false
    @State private var errorMessage: String?

    private let network = NetworkManager.shared

    private var isValid: Bool {
        !name.isEmpty && Double(calories) != nil && Double(protein) != nil
        && Double(carbs) != nil && Double(fat) != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Food Details") {
                    TextField("Food Name", text: $name)
                    TextField("Brand (optional)", text: $brand)
                }

                Section("Nutrition per 100g") {
                    fieldRow("Calories (kcal)", text: $calories)
                    fieldRow("Protein (g)", text: $protein)
                    fieldRow("Carbs (g)", text: $carbs)
                    fieldRow("Fat (g)", text: $fat)
                    fieldRow("Fiber (g, optional)", text: $fiber)
                    fieldRow("Sugar (g, optional)", text: $sugar)
                }

                Section("Serving") {
                    fieldRow("Default serving size (g)", text: $servingSize)
                }

                if let error = errorMessage {
                    Section {
                        Text(error)
                            .foregroundStyle(.red)
                            .font(.caption)
                    }
                }

                Section {
                    Button {
                        Task { await createFood() }
                    } label: {
                        HStack {
                            Spacer()
                            if isSubmitting {
                                ProgressView().tint(.white)
                            } else {
                                Text("Create Food")
                                    .fontWeight(.semibold)
                            }
                            Spacer()
                        }
                    }
                    .listRowBackground(isValid ? Color.green : Color.gray.opacity(0.3))
                    .foregroundStyle(.white)
                    .disabled(!isValid || isSubmitting)
                }
            }
            .navigationTitle("Create Custom Food")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func fieldRow(_ label: String, text: Binding<String>) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            TextField("0", text: text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 80)
        }
    }

    private func createFood() async {
        isSubmitting = true
        errorMessage = nil

        let body = CreateFoodRequest(
            name: name,
            brand: brand.isEmpty ? nil : brand,
            caloriesPer100G: Double(calories) ?? 0,
            proteinPer100G: Double(protein) ?? 0,
            carbsPer100G: Double(carbs) ?? 0,
            fatPer100G: Double(fat) ?? 0,
            fiberPer100G: Double(fiber),
            sugarPer100G: Double(sugar),
            servingSize: Double(servingSize) ?? 100,
            servingUnit: "g"
        )

        do {
            let response: APIResponse<Food> = try await network.request(
                endpoint: "/food/custom",
                method: .POST,
                body: body
            )
            if let food = response.data {
                onCreated(food)
                dismiss()
            }
        } catch {
            errorMessage = error.localizedDescription
        }

        isSubmitting = false
    }
}

private struct CreateFoodRequest: Encodable {
    let name: String
    let brand: String?
    let caloriesPer100G: Double
    let proteinPer100G: Double
    let carbsPer100G: Double
    let fatPer100G: Double
    let fiberPer100G: Double?
    let sugarPer100G: Double?
    let servingSize: Double
    let servingUnit: String
}
