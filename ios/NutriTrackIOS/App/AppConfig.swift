import Foundation

enum AppConfig {
    #if DEBUG
    static let baseURL = "http://localhost:3000/api"
    #else
    static let baseURL = "https://api.nutritrack.app/api"
    #endif

    static let appName = "NutriTrack"
    static let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"

    enum Endpoints {
        static let login = "/auth/login"
        static let register = "/auth/register"
        static let me = "/auth/me"
        static let appleLogin = "/auth/apple"
        static let googleLogin = "/auth/google"
        static let onboarding = "/users/onboarding"
        static let profile = "/users/profile"
        static let targets = "/users/targets"
        static let foodSearch = "/food/search"
        static let foodBarcode = "/food/barcode"
        static let mealLog = "/meals"
        static let dailyTotals = "/meals/daily"
        static let weeklySummary = "/meals/weekly"
        static let monthlySummary = "/meals/monthly"
        static let coach = "/coach/debrief"
        static let exercises = "/exercises"
        static let workouts = "/workouts"
        static let workoutTemplates = "/workout-templates"
    }
}
