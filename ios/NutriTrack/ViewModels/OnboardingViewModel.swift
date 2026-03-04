import Foundation
import Observation

@Observable
@MainActor
final class OnboardingViewModel {
    var currentStep = 1
    let totalSteps = 4

    // Step 1: Goal
    var goal: FitnessGoal = .loseWeight

    // Step 2: Body Stats
    var age: String = ""
    var weight: String = ""
    var height: String = ""
    var activityLevel: ActivityLevel = .moderatelyActive

    // Step 3: Dietary Preferences
    var dietaryPreferences: Set<DietaryPreference> = []

    // Step 4: Calculated Targets (editable)
    var targetCalories: Int = 2000
    var targetProtein: Int = 150
    var targetCarbs: Int = 200
    var targetFat: Int = 67

    var isLoading = false
    var errorMessage: String?

    var progress: Double {
        Double(currentStep) / Double(totalSteps)
    }

    var canProceed: Bool {
        switch currentStep {
        case 1: return true
        case 2: return !age.isEmpty && !weight.isEmpty && !height.isEmpty
        case 3: return true
        case 4: return true
        default: return false
        }
    }

    func nextStep() {
        if currentStep == 2 {
            calculateTargets()
        }
        if currentStep < totalSteps {
            currentStep += 1
        }
    }

    func previousStep() {
        if currentStep > 1 {
            currentStep -= 1
        }
    }

    func togglePreference(_ pref: DietaryPreference) {
        if pref == .none {
            dietaryPreferences = [.none]
        } else {
            dietaryPreferences.remove(.none)
            if dietaryPreferences.contains(pref) {
                dietaryPreferences.remove(pref)
            } else {
                dietaryPreferences.insert(pref)
            }
        }
    }

    func calculateTargets() {
        guard let ageVal = Int(age),
              let weightVal = Double(weight),
              let heightVal = Double(height) else { return }

        // Mifflin-St Jeor BMR estimation
        let bmr = (10 * weightVal) + (6.25 * heightVal) - (5 * Double(ageVal)) - 161
        let multiplier: Double = switch activityLevel {
        case .sedentary: 1.2
        case .lightlyActive: 1.375
        case .moderatelyActive: 1.55
        case .veryActive: 1.725
        case .extraActive: 1.9
        }
        let tdee = bmr * multiplier

        switch goal {
        case .loseWeight:
            targetCalories = Int(tdee - 500)
            targetProtein = Int(weightVal * 2.0)
            targetFat = Int(Double(targetCalories) * 0.25 / 9)
            targetCarbs = (targetCalories - (targetProtein * 4) - (targetFat * 9)) / 4
        case .buildMuscle:
            targetCalories = Int(tdee + 300)
            targetProtein = Int(weightVal * 2.2)
            targetFat = Int(Double(targetCalories) * 0.28 / 9)
            targetCarbs = (targetCalories - (targetProtein * 4) - (targetFat * 9)) / 4
        }
    }

    func completeOnboarding() async -> Bool {
        isLoading = true
        errorMessage = nil

        let request = OnboardingRequest(
            goal: goal,
            age: Int(age) ?? 25,
            weight: Double(weight) ?? 70,
            height: Double(height) ?? 170,
            activityLevel: activityLevel,
            dietaryPreferences: Array(dietaryPreferences),
            targets: Targets(
                calories: targetCalories,
                protein: targetProtein,
                carbs: targetCarbs,
                fat: targetFat
            )
        )

        do {
            let _: APIResponse<User> = try await NetworkManager.shared.request(
                endpoint: AppConfig.Endpoints.onboarding,
                method: .POST,
                body: request
            )
            isLoading = false
            return true
        } catch {
            errorMessage = error.localizedDescription
            isLoading = false
            return false
        }
    }
}
