import Foundation
import Observation

@Observable
@MainActor
final class HistoryViewModel {
    var selectedDate: Date = .now
    var dailyLog: [MealLog] = []
    var dailyTotals: DailyTotals = .empty
    var weeklySummary: WeeklySummary?
    var monthlySummary: MonthlySummary?
    var isLoading = false
    var errorMessage: String?
    var selectedTab: HistoryTab = .daily

    private let network = NetworkManager.shared
    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    enum HistoryTab: String, CaseIterable, Identifiable {
        case daily = "Daily"
        case weekly = "Weekly"
        case monthly = "Monthly"

        var id: String { rawValue }
    }

    func loadDay(date: Date? = nil) async {
        if let date { selectedDate = date }
        isLoading = true

        let dateString = dateFormatter.string(from: selectedDate)

        do {
            async let totalsReq: APIResponse<DailyTotals> = network.request(
                endpoint: "\(AppConfig.Endpoints.dailyTotals)?date=\(dateString)"
            )
            async let mealsReq: APIResponse<[MealLog]> = network.request(
                endpoint: "\(AppConfig.Endpoints.mealLog)?date=\(dateString)"
            )

            let (totalsRes, mealsRes) = try await (totalsReq, mealsReq)
            dailyTotals = totalsRes.data ?? .empty
            dailyLog = mealsRes.data ?? []
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func loadWeekly() async {
        isLoading = true
        let dateString = dateFormatter.string(from: selectedDate)

        do {
            let response: APIResponse<WeeklySummary> = try await network.request(
                endpoint: "\(AppConfig.Endpoints.weeklySummary)?date=\(dateString)"
            )
            weeklySummary = response.data
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func loadMonthly() async {
        isLoading = true
        let dateString = dateFormatter.string(from: selectedDate)

        do {
            let response: APIResponse<MonthlySummary> = try await network.request(
                endpoint: "\(AppConfig.Endpoints.monthlySummary)?date=\(dateString)"
            )
            monthlySummary = response.data
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func loadCurrentTab() async {
        switch selectedTab {
        case .daily: await loadDay()
        case .weekly: await loadWeekly()
        case .monthly: await loadMonthly()
        }
    }

    func deleteMeal(_ meal: MealLog) async {
        do {
            try await network.request(
                endpoint: "\(AppConfig.Endpoints.mealLog)/\(meal.id)",
                method: .DELETE
            )
            await loadDay()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
