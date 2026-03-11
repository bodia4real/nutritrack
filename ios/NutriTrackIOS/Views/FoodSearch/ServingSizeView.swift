import SwiftUI

struct ServingSizeView: View {
    let food: Food
    let mealSlot: MealSlotType
    let date: Date
    let onAdded: () -> Void

    @State private var servingGrams: String
    @State private var isAdding = false
    @State private var vm = FoodSearchViewModel()

    init(food: Food, mealSlot: MealSlotType, date: Date, onAdded: @escaping () -> Void) {
        self.food = food
        self.mealSlot = mealSlot
        self.date = date
        self.onAdded = onAdded
        _servingGrams = State(initialValue: String(format: "%.0f", food.servingSize))
    }

    private var currentGrams: Double {
        Double(servingGrams) ?? food.servingSize
    }

    private var nutrition: NutritionInfo {
        food.nutritionForServing(currentGrams)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                foodHeader
                servingPicker
                nutritionGrid
                addButton
            }
            .padding(20)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Serving Size")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var foodHeader: some View {
        VStack(spacing: 8) {
            Image(systemName: "fork.knife.circle.fill")
                .font(.system(size: 48))
                .foregroundStyle(.green.gradient)

            Text(food.name)
                .font(.title3.bold())
                .multilineTextAlignment(.center)

            if let brand = food.brand, !brand.isEmpty {
                Text(brand)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Label(mealSlot.displayName, systemImage: mealSlot.icon)
                .font(.caption.weight(.medium))
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(.green.opacity(0.12), in: .capsule)
                .foregroundStyle(.green)
        }
    }

    private var servingPicker: some View {
        VStack(spacing: 12) {
            Text("Serving Size")
                .font(.headline)

            HStack(spacing: 16) {
                servingPreset(label: "½", grams: food.servingSize * 0.5)
                servingPreset(label: "1×", grams: food.servingSize)
                servingPreset(label: "1½", grams: food.servingSize * 1.5)
                servingPreset(label: "2×", grams: food.servingSize * 2)
            }

            HStack {
                TextField("Amount", text: $servingGrams)
                    .keyboardType(.decimalPad)
                    .font(.title2.weight(.semibold).monospacedDigit())
                    .multilineTextAlignment(.center)
                    .frame(width: 100)
                    .padding(12)
                    .background(.ultraThinMaterial, in: .rect(cornerRadius: 12))

                Text("grams")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.background)
                .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
        )
    }

    private func servingPreset(label: String, grams: Double) -> some View {
        Button {
            servingGrams = String(format: "%.0f", grams)
        } label: {
            Text(label)
                .font(.subheadline.weight(.medium))
                .frame(width: 48, height: 36)
                .background(
                    currentGrams == grams
                        ? AnyShapeStyle(.green.opacity(0.15))
                        : AnyShapeStyle(.quaternary),
                    in: .rect(cornerRadius: 8)
                )
                .foregroundStyle(currentGrams == grams ? .green : .primary)
        }
        .buttonStyle(.plain)
    }

    private var nutritionGrid: some View {
        VStack(spacing: 12) {
            Text("Nutrition")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                NutritionCell(label: "Calories", value: "\(nutrition.calories)", unit: "kcal", color: .orange)
                NutritionCell(label: "Protein", value: String(format: "%.1f", nutrition.protein), unit: "g", color: .blue)
                NutritionCell(label: "Carbs", value: String(format: "%.1f", nutrition.carbs), unit: "g", color: .orange)
                NutritionCell(label: "Fat", value: String(format: "%.1f", nutrition.fat), unit: "g", color: .purple)
                NutritionCell(label: "Fiber", value: String(format: "%.1f", nutrition.fiber), unit: "g", color: .green)
                NutritionCell(label: "Sugar", value: String(format: "%.1f", nutrition.sugar), unit: "g", color: .pink)
            }
        }
    }

    private var addButton: some View {
        Button {
            Task {
                isAdding = true
                vm.selectedFood = food
                vm.selectedMealSlot = mealSlot
                vm.selectedDate = date
                vm.servingSize = servingGrams
                if await vm.addMealLog() {
                    onAdded()
                }
                isAdding = false
            }
        } label: {
            Group {
                if isAdding {
                    ProgressView()
                        .tint(.white)
                } else {
                    Label("Add to \(mealSlot.displayName)", systemImage: "plus.circle.fill")
                        .fontWeight(.semibold)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 54)
        }
        .buttonStyle(.borderedProminent)
        .tint(.green)
        .clipShape(.rect(cornerRadius: 14))
        .disabled(isAdding || currentGrams <= 0)
    }
}

private struct NutritionCell: View {
    let label: String
    let value: String
    let unit: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3.weight(.bold).monospacedDigit())
                .foregroundStyle(color)

            Text("\(label) (\(unit))")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(color.opacity(0.08))
        )
    }
}

#Preview {
    NavigationStack {
        ServingSizeView(
            food: Food(
                id: "1", name: "Chicken Breast", brand: "Generic",
                barcode: nil, servingSize: 100, servingUnit: "g",
                caloriesPer100g: 165, proteinPer100g: 31,
                carbsPer100g: 0, fatPer100g: 3.6,
                fiberPer100g: 0, sugarPer100g: 0
            ),
            mealSlot: .lunch,
            date: .now
        ) {}
    }
}
