import Foundation
import Observation
import Combine

@Observable
@MainActor
final class FoodSearchViewModel {
    var searchQuery = ""
    var searchResults: [Food] = []
    var recentFoods: [Food] = []
    var isSearching = false
    var errorMessage: String?
    var selectedFood: Food?
    var selectedMealSlot: MealSlotType = .breakfast
    var servingSize: String = ""
    var selectedDate: Date = .now

    private let network = NetworkManager.shared
    private var searchTask: Task<Void, Never>?

    func search() {
        searchTask?.cancel()

        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard query.count >= 2 else {
            searchResults = []
            return
        }

        searchTask = Task {
            try? await Task.sleep(for: .milliseconds(150))
            guard !Task.isCancelled else { return }

            isSearching = true

            do {
                let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
                let response: APIResponse<[Food]> = try await network.request(
                    endpoint: "\(AppConfig.Endpoints.foodSearch)?q=\(encoded)&limit=25"
                )
                if !Task.isCancelled {
                    searchResults = response.data ?? []
                }
            } catch {
                if !Task.isCancelled {
                    errorMessage = error.localizedDescription
                }
            }

            isSearching = false
        }
    }

    func loadRecentFoods() async {
        do {
            let response: APIResponse<[Food]> = try await network.request(
                endpoint: "\(AppConfig.Endpoints.foodSearch)?recent=true"
            )
            recentFoods = response.data ?? []
        } catch {
            // Silently fail for recents
        }
    }

    func lookupBarcode(_ barcode: String) async {
        isSearching = true
        errorMessage = nil

        do {
            let response: APIResponse<Food> = try await network.request(
                endpoint: "\(AppConfig.Endpoints.foodBarcode)/\(barcode)"
            )
            if let food = response.data {
                selectedFood = food
                servingSize = String(format: "%.0f", food.servingSize)
            } else {
                errorMessage = "Food not found for this barcode"
            }
        } catch {
            errorMessage = error.localizedDescription
        }

        isSearching = false
    }

    func addMealLog() async -> Bool {
        guard let food = selectedFood,
              let grams = Double(servingSize) else { return false }

        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"

        let body = MealLogRequest(
            foodId: food.id,
            mealSlot: selectedMealSlot.rawValue,
            servingSizeLabel: "\(Int(grams))g",
            servingSizeGrams: grams,
            loggedAt: dateFormatter.string(from: selectedDate)
        )

        do {
            let _: APIResponse<MealLog> = try await network.request(
                endpoint: AppConfig.Endpoints.mealLog,
                method: .POST,
                body: body
            )
            return true
        } catch NetworkError.decodingFailed {
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func selectFood(_ food: Food) {
        selectedFood = food
        servingSize = String(format: "%.0f", food.servingSize)
    }

    func clearSelection() {
        selectedFood = nil
        servingSize = ""
    }

    func clearSearch() {
        searchQuery = ""
        searchResults = []
    }
}

private struct MealLogRequest: Encodable {
    let foodId: String
    let mealSlot: String
    let servingSizeLabel: String
    let servingSizeGrams: Double
    let loggedAt: String
}
