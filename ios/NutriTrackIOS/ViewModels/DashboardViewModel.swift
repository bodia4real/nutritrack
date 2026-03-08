import Foundation
import Observation

@Observable
@MainActor
final class DashboardViewModel {
    var dailyTotals: DailyTotals = .empty
    var targets: Targets = Targets(calories: 2000, protein: 150, carbs: 200, fat: 67)
    var mealSlots: [MealSlotType: [MealLog]] = [:]
    var selectedDate: Date = .now
    var isLoading = false
    var errorMessage: String?
    var coachSession: CoachSession?

    private let network = NetworkManager.shared
    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    var formattedDate: String {
        if Calendar.current.isDateInToday(selectedDate) {
            return "Today"
        } else if Calendar.current.isDateInYesterday(selectedDate) {
            return "Yesterday"
        }
        let f = DateFormatter()
        f.dateFormat = "EEEE, MMM d"
        return f.string(from: selectedDate)
    }

    var calorieProgress: Double {
        guard targets.calories > 0 else { return 0 }
        return min(Double(dailyTotals.calories) / Double(targets.calories), 1.0)
    }

    var caloriesRemaining: Int {
        max(targets.calories - dailyTotals.calories, 0)
    }

    var caloriesExcess: Int {
        max(dailyTotals.calories - targets.calories, 0)
    }

    func loadDay(date: Date? = nil) async {
        if let date { selectedDate = date }
        isLoading = true

        let dateString = dateFormatter.string(from: selectedDate)

        async let totalsTask: APIResponse<DailyTotals>? = {
            try? await network.request(
                endpoint: "\(AppConfig.Endpoints.dailyTotals)?date=\(dateString)"
            )
        }()
        async let mealsTask: APIResponse<[MealLog]>? = {
            try? await network.request(
                endpoint: "\(AppConfig.Endpoints.mealLog)?date=\(dateString)"
            )
        }()
        async let targetsTask: APIResponse<Targets>? = {
            try? await network.request(
                endpoint: AppConfig.Endpoints.targets
            )
        }()

        let (totalsRes, mealsRes, targetsRes) = await (totalsTask, mealsTask, targetsTask)

        if let data = totalsRes?.data { dailyTotals = data }
        if let t = targetsRes?.data { targets = t }

        var grouped: [MealSlotType: [MealLog]] = [:]
        for slot in MealSlotType.allCases { grouped[slot] = [] }
        for meal in mealsRes?.data ?? [] {
            grouped[meal.mealSlot, default: []].append(meal)
        }
        mealSlots = grouped

        isLoading = false
    }

    func deleteMeal(_ meal: MealLog) async {
        do {
            try await network.request(
                endpoint: "\(AppConfig.Endpoints.mealLog)/\(meal.id)",
                method: .DELETE
            ) as Void
            await loadDay()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadCoachDebrief() async {
        let dateString = dateFormatter.string(from: selectedDate)
        do {
            let response: APIResponse<CoachSession> = try await network.request(
                endpoint: "\(AppConfig.Endpoints.coach)?date=\(dateString)"
            )
            coachSession = response.data
        } catch {
            // Coach debrief is optional
        }
    }

    func goToPreviousDay() async {
        selectedDate = Calendar.current.date(byAdding: .day, value: -1, to: selectedDate) ?? selectedDate
        await loadDay()
    }

    func goToNextDay() async {
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: selectedDate) ?? selectedDate
        guard tomorrow <= .now else { return }
        selectedDate = tomorrow
        await loadDay()
    }
}
