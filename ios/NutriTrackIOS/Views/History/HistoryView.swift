import SwiftUI

struct HistoryView: View {
    @State private var vm = HistoryViewModel()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("View", selection: $vm.selectedTab) {
                    ForEach(HistoryViewModel.HistoryTab.allCases) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)

                switch vm.selectedTab {
                case .daily:
                    dailyView
                case .weekly:
                    weeklyView
                case .monthly:
                    monthlyView
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("History")
            .onChange(of: vm.selectedTab) { _, _ in
                Task { await vm.loadCurrentTab() }
            }
            .task {
                await vm.loadDay()
            }
        }
    }

    // MARK: - Daily View

    private var dailyView: some View {
        ScrollView {
            VStack(spacing: 16) {
                DatePicker(
                    "Select Date",
                    selection: $vm.selectedDate,
                    in: ...Date.now,
                    displayedComponents: .date
                )
                .datePickerStyle(.graphical)
                .tint(.green)
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(.background)
                )
                .onChange(of: vm.selectedDate) { _, _ in
                    Task { await vm.loadDay() }
                }

                if vm.isLoading {
                    ProgressView()
                        .padding()
                } else {
                    dailySummaryCard
                    dailyMealsList
                }
            }
            .padding(16)
        }
    }

    private var dailySummaryCard: some View {
        VStack(spacing: 12) {
            Text("Daily Summary")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 0) {
                SummaryStatView(label: "Calories", value: "\(vm.dailyTotals.calories)", color: .orange)
                SummaryStatView(label: "Protein", value: "\(vm.dailyTotals.proteinInt)g", color: .blue)
                SummaryStatView(label: "Carbs", value: "\(vm.dailyTotals.carbsInt)g", color: .orange)
                SummaryStatView(label: "Fat", value: "\(vm.dailyTotals.fatInt)g", color: .purple)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.background)
                .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
        )
    }

    private var dailyMealsList: some View {
        ForEach(vm.dailyLog) { meal in
            HStack(spacing: 12) {
                Image(systemName: meal.mealSlot.icon)
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .frame(width: 32)

                VStack(alignment: .leading, spacing: 2) {
                    Text(meal.food.name)
                        .font(.subheadline.weight(.medium))

                    Text("\(Int(meal.servingSize))g · \(meal.mealSlot.displayName)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text("\(meal.nutrition.calories) kcal")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)

                Button(role: .destructive) {
                    Task { await vm.deleteMeal(meal) }
                } label: {
                    Image(systemName: "trash")
                        .font(.subheadline)
                }
                .buttonStyle(.plain)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(.background)
            )
            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                Button(role: .destructive) {
                    Task { await vm.deleteMeal(meal) }
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            }
        }
    }

    // MARK: - Weekly View

    private var weeklyView: some View {
        ScrollView {
            VStack(spacing: 16) {
                if vm.isLoading {
                    ProgressView()
                        .padding(40)
                } else if let weekly = vm.weeklySummary {
                    weeklySummaryHeader(weekly)
                    TrendChartsView(dailyData: weekly.dailyBreakdown)
                } else {
                    ContentUnavailableView(
                        "No Weekly Data",
                        systemImage: "chart.bar",
                        description: Text("Log meals to see your weekly trends")
                    )
                }
            }
            .padding(16)
        }
    }

    private func weeklySummaryHeader(_ weekly: WeeklySummary) -> some View {
        VStack(spacing: 8) {
            Text("Weekly Average")
                .font(.headline)

            HStack(spacing: 0) {
                SummaryStatView(label: "Calories", value: "\(weekly.averageCalories)", color: .orange)
                SummaryStatView(label: "Protein", value: "\(Int(weekly.averageProtein))g", color: .blue)
                SummaryStatView(label: "Carbs", value: "\(Int(weekly.averageCarbs))g", color: .orange)
                SummaryStatView(label: "Fat", value: "\(Int(weekly.averageFat))g", color: .purple)
            }

            Text("\(weekly.daysLogged) days logged")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.background)
                .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
        )
    }

    // MARK: - Monthly View

    private var monthlyView: some View {
        ScrollView {
            VStack(spacing: 16) {
                if vm.isLoading {
                    ProgressView()
                        .padding(40)
                } else if let monthly = vm.monthlySummary {
                    monthlySummaryHeader(monthly)
                } else {
                    ContentUnavailableView(
                        "No Monthly Data",
                        systemImage: "calendar",
                        description: Text("Keep logging to see monthly trends")
                    )
                }
            }
            .padding(16)
        }
    }

    private func monthlySummaryHeader(_ monthly: MonthlySummary) -> some View {
        VStack(spacing: 8) {
            Text("Monthly Average")
                .font(.headline)

            HStack(spacing: 0) {
                SummaryStatView(label: "Calories", value: "\(monthly.averageCalories)", color: .orange)
                SummaryStatView(label: "Protein", value: "\(Int(monthly.averageProtein))g", color: .blue)
                SummaryStatView(label: "Carbs", value: "\(Int(monthly.averageCarbs))g", color: .orange)
                SummaryStatView(label: "Fat", value: "\(Int(monthly.averageFat))g", color: .purple)
            }

            Text("\(monthly.daysLogged) days logged")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.background)
                .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
        )
    }
}

private struct SummaryStatView: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.headline.monospacedDigit())
                .foregroundStyle(color)

            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    HistoryView()
}
