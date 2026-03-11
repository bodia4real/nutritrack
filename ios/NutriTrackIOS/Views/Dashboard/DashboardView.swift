import SwiftUI

struct DashboardView: View {
    @State private var vm = DashboardViewModel()
    @State private var showFoodSearch = false
    @State private var selectedMealSlot: MealSlotType = .breakfast

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    dateNavigator
                    calorieSection
                    macroSection
                    mealSlotsSection
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Dashboard")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        SettingsView()
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
            .refreshable {
                await vm.loadDay()
            }
            .task {
                await vm.loadDay()
            }
            .sheet(isPresented: $showFoodSearch) {
                FoodSearchView(mealSlot: selectedMealSlot, date: vm.selectedDate) {
                    Task { await vm.loadDay() }
                }
            }
        }
    }

    // MARK: - Date Navigator

    private var dateNavigator: some View {
        HStack {
            Button {
                Task { await vm.goToPreviousDay() }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(vm.formattedDate)
                .font(.headline)

            Spacer()

            Button {
                Task { await vm.goToNextDay() }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Calendar.current.isDateInToday(vm.selectedDate) ? .quaternary : .secondary)
            }
            .disabled(Calendar.current.isDateInToday(vm.selectedDate))
        }
        .padding(.vertical, 8)
    }

    // MARK: - Calorie Ring

    private var calorieSection: some View {
        VStack(spacing: 16) {
            CalorieRingView(
                consumed: vm.dailyTotals.calories,
                target: vm.targets.calories,
                remaining: vm.caloriesRemaining
            )
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(.background)
                .shadow(color: .black.opacity(0.04), radius: 10, y: 4)
        )
    }

    // MARK: - Macro Bars

    private var macroSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Macros")
                .font(.headline)

            MacroProgressGroup(
                totals: vm.dailyTotals,
                targets: vm.targets
            )
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.background)
                .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
        )
    }

    // MARK: - Meal Slots

    private var mealSlotsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Meals")
                .font(.headline)

            ForEach(MealSlotType.allCases) { slot in
                MealSlotCard(
                    slot: slot,
                    meals: vm.mealSlots[slot] ?? [],
                    onAddTapped: {
                        selectedMealSlot = slot
                        showFoodSearch = true
                    },
                    onDeleteMeal: { meal in
                        Task { await vm.deleteMeal(meal) }
                    }
                )
            }
        }
    }
}

#Preview {
    DashboardView()
}
