import Foundation

// MARK: - Auth

struct AuthResponse: Codable {
    let token: String
    let user: User
}

struct LoginRequest: Codable {
    let email: String
    let password: String
}

struct RegisterRequest: Codable {
    let email: String
    let password: String
    let name: String
}

// MARK: - User

struct User: Codable, Identifiable {
    let id: String
    let email: String
    let name: String
    let avatarURL: String?
    let onboardingComplete: Bool
    let createdAt: String?

    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case email, name
        case avatarURL = "avatarUrl"
        case onboardingComplete, createdAt
    }
}

struct UserProfile: Codable {
    let age: Int
    let weight: Double
    let height: Double
    let activityLevel: ActivityLevel
    let goal: FitnessGoal
    let dietaryPreferences: [DietaryPreference]
    let targets: Targets
}

// MARK: - Enums

enum FitnessGoal: String, Codable, CaseIterable {
    case loseWeight = "lose_weight"
    case buildMuscle = "build_muscle"
}

enum ActivityLevel: String, Codable, CaseIterable {
    case sedentary
    case lightlyActive = "lightly_active"
    case moderatelyActive = "moderately_active"
    case veryActive = "very_active"
    case extraActive = "extra_active"

    var displayName: String {
        switch self {
        case .sedentary: return "Sedentary"
        case .lightlyActive: return "Lightly Active"
        case .moderatelyActive: return "Moderately Active"
        case .veryActive: return "Very Active"
        case .extraActive: return "Extra Active"
        }
    }

    var description: String {
        switch self {
        case .sedentary: return "Little or no exercise"
        case .lightlyActive: return "Light exercise 1-3 days/week"
        case .moderatelyActive: return "Moderate exercise 3-5 days/week"
        case .veryActive: return "Hard exercise 6-7 days/week"
        case .extraActive: return "Very hard exercise & physical job"
        }
    }
}

enum DietaryPreference: String, Codable, CaseIterable, Identifiable {
    case vegetarian, vegan, pescatarian, keto
    case paleo, glutenFree = "gluten_free"
    case dairyFree = "dairy_free"
    case halal, kosher
    case none

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .vegetarian: return "Vegetarian"
        case .vegan: return "Vegan"
        case .pescatarian: return "Pescatarian"
        case .keto: return "Keto"
        case .paleo: return "Paleo"
        case .glutenFree: return "Gluten Free"
        case .dairyFree: return "Dairy Free"
        case .halal: return "Halal"
        case .kosher: return "Kosher"
        case .none: return "No Preference"
        }
    }

    var icon: String {
        switch self {
        case .vegetarian: return "leaf"
        case .vegan: return "leaf.fill"
        case .pescatarian: return "fish"
        case .keto: return "flame"
        case .paleo: return "bolt"
        case .glutenFree: return "xmark.circle"
        case .dairyFree: return "drop.triangle"
        case .halal: return "star"
        case .kosher: return "star.circle"
        case .none: return "fork.knife"
        }
    }
}

enum MealSlotType: String, Codable, CaseIterable, Identifiable {
    case breakfast, lunch, dinner, snack

    var id: String { rawValue }

    var displayName: String { rawValue.capitalized }

    var icon: String {
        switch self {
        case .breakfast: return "sunrise"
        case .lunch: return "sun.max"
        case .dinner: return "moon.stars"
        case .snack: return "carrot"
        }
    }

    var color: String {
        switch self {
        case .breakfast: return "orange"
        case .lunch: return "yellow"
        case .dinner: return "indigo"
        case .snack: return "green"
        }
    }
}

// MARK: - Targets

struct Targets: Codable {
    var calories: Int
    var protein: Int
    var carbs: Int
    var fat: Int
}

// MARK: - Food

struct Food: Codable, Identifiable {
    let id: String
    let name: String
    let brand: String?
    let barcode: String?
    let servingSize: Double
    let servingUnit: String
    let caloriesPer100g: Double
    let proteinPer100g: Double
    let carbsPer100g: Double
    let fatPer100g: Double
    let fiberPer100g: Double?
    let sugarPer100g: Double?

    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case name, brand, barcode
        case servingSize, servingUnit
        case caloriesPer100g, proteinPer100g
        case carbsPer100g, fatPer100g
        case fiberPer100g, sugarPer100g
    }

    func nutritionForServing(_ grams: Double) -> NutritionInfo {
        let factor = grams / 100.0
        return NutritionInfo(
            calories: Int(caloriesPer100g * factor),
            protein: proteinPer100g * factor,
            carbs: carbsPer100g * factor,
            fat: fatPer100g * factor,
            fiber: (fiberPer100g ?? 0) * factor,
            sugar: (sugarPer100g ?? 0) * factor
        )
    }
}

struct NutritionInfo {
    let calories: Int
    let protein: Double
    let carbs: Double
    let fat: Double
    let fiber: Double
    let sugar: Double
}

// MARK: - Meal Log

struct MealLog: Codable, Identifiable {
    let id: String
    let userId: String
    let date: String
    let mealSlot: MealSlotType
    let food: Food
    let servingSize: Double
    let servingUnit: String
    let nutrition: MealNutrition

    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case userId, date, mealSlot
        case food, servingSize, servingUnit, nutrition
    }
}

struct MealNutrition: Codable {
    let calories: Int
    let protein: Double
    let carbs: Double
    let fat: Double
}

// MARK: - Daily Totals

struct DailyTotals: Codable {
    let date: String
    let calories: Int
    let protein: Double
    let carbs: Double
    let fat: Double
    let mealBreakdown: [MealSlotType: MealSlotTotals]?

    var proteinInt: Int { Int(protein.rounded()) }
    var carbsInt: Int { Int(carbs.rounded()) }
    var fatInt: Int { Int(fat.rounded()) }

    static let empty = DailyTotals(
        date: "",
        calories: 0,
        protein: 0,
        carbs: 0,
        fat: 0,
        mealBreakdown: nil
    )
}

struct MealSlotTotals: Codable {
    let calories: Int
    let protein: Double
    let carbs: Double
    let fat: Double
    let items: Int
}

// MARK: - Coach

struct CoachSession: Codable, Identifiable {
    let id: String
    let date: String
    let summary: String
    let highlights: [String]
    let suggestions: [String]
    let overallScore: Int

    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case date, summary, highlights, suggestions, overallScore
    }
}

// MARK: - Weekly / Monthly Summary

struct WeeklySummary: Codable {
    let startDate: String
    let endDate: String
    let averageCalories: Int
    let averageProtein: Double
    let averageCarbs: Double
    let averageFat: Double
    let daysLogged: Int
    let dailyBreakdown: [DailyTotals]
}

struct MonthlySummary: Codable {
    let month: String
    let averageCalories: Int
    let averageProtein: Double
    let averageCarbs: Double
    let averageFat: Double
    let daysLogged: Int
    let weeklyBreakdown: [WeeklySummary]
}

// MARK: - API Response Wrappers

struct APIResponse<T: Codable>: Codable {
    let success: Bool
    let data: T?
    let message: String?
}

struct PaginatedResponse<T: Codable>: Codable {
    let success: Bool
    let data: [T]
    let total: Int
    let page: Int
    let limit: Int
}

// MARK: - Onboarding Request

struct OnboardingRequest: Codable {
    let goal: FitnessGoal
    let age: Int
    let weight: Double
    let height: Double
    let activityLevel: ActivityLevel
    let dietaryPreferences: [DietaryPreference]
    let targets: Targets
}
