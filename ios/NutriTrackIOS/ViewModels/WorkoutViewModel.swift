import Foundation
import Observation

@Observable
@MainActor
final class WorkoutViewModel {
    var activeWorkout: Workout?
    var activeSets: [WorkoutSet] = []
    var exercises: [Exercise] = []
    var templates: [WorkoutTemplate] = []
    var workoutHistory: [Workout] = []
    var heatmapStats: [MuscleHeatmapStat] = []
    var exerciseHistory: [ExerciseHistoryPoint] = []
    var exercisePR: ExercisePersonalRecord?

    var isLoading = false
    var errorMessage: String?

    var restTimerSeconds: Int = 60
    var restTimerRemaining: Int = 0
    var isRestTimerActive = false

    private let network = NetworkManager.shared
    private var restTimerTask: Task<Void, Never>?

    func loadExercises(query: String = "", muscle: MuscleGroup? = nil) async {
        isLoading = true
        defer { isLoading = false }
        let q = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        var endpoint = "\(AppConfig.Endpoints.exercises)?q=\(q)"
        if let muscle {
            endpoint += "&muscle=\(muscle.rawValue)"
        }
        do {
            let response: APIResponse<[Exercise]> = try await network.request(endpoint: endpoint)
            exercises = response.data ?? []
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func startWorkout(name: String? = nil, startedAt: Date? = nil) async {
        isLoading = true
        defer { isLoading = false }
        do {
            struct StartWorkoutRequest: Encodable {
                let name: String?
                let startedAt: String?
            }
            let isoDate = startedAt.map { ISO8601DateFormatter().string(from: Calendar.current.startOfDay(for: $0)) }
            let body = StartWorkoutRequest(name: name, startedAt: isoDate)
            let response: APIResponse<Workout> = try await network.request(
                endpoint: AppConfig.Endpoints.workouts,
                method: .POST,
                body: body
            )
            activeWorkout = response.data
            activeSets = response.data?.sets ?? []
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func deleteWorkout(id: String) async {
        do {
            try await network.request(
                endpoint: "\(AppConfig.Endpoints.workouts)/\(id)",
                method: .DELETE
            ) as Void
            workoutHistory.removeAll { $0.id == id }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadWorkout(id: String) async {
        isLoading = true
        defer { isLoading = false }
        do {
            let response: APIResponse<Workout> = try await network.request(
                endpoint: "\(AppConfig.Endpoints.workouts)/\(id)"
            )
            activeWorkout = response.data
            activeSets = response.data?.sets ?? []
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func addSet(workoutId: String, exerciseId: String, setNumber: Int, reps: Int?, weightKg: Double?, durationSeconds: Int?, distanceKm: Double?, isWarmup: Bool, restSeconds: Int? = nil) async {
        do {
            struct CreateSetRequest: Encodable {
                let exerciseId: String
                let setNumber: Int
                let reps: Int?
                let weightKg: Double?
                let durationSeconds: Int?
                let distanceKm: Double?
                let isWarmup: Bool
            }
            let body = CreateSetRequest(
                exerciseId: exerciseId,
                setNumber: setNumber,
                reps: reps,
                weightKg: weightKg,
                durationSeconds: durationSeconds,
                distanceKm: distanceKm,
                isWarmup: isWarmup
            )
            let response: APIResponse<WorkoutSet> = try await network.request(
                endpoint: "\(AppConfig.Endpoints.workouts)/\(workoutId)/sets",
                method: .POST,
                body: body
            )
            if let set = response.data {
                activeSets.append(set)
                if let rest = restSeconds, rest > 0 {
                    restTimerSeconds = rest
                }
                startRestTimer()
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func deleteSet(workoutId: String, setId: String) async {
        do {
            try await network.request(
                endpoint: "\(AppConfig.Endpoints.workouts)/\(workoutId)/sets/\(setId)",
                method: .DELETE
            ) as Void
            activeSets.removeAll { $0.id == setId }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func finishWorkout(durationSeconds: Int?, caloriesBurned: Int?, notes: String?) async {
        guard let workout = activeWorkout else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            struct FinishWorkoutRequest: Encodable {
                let durationSeconds: Int?
                let caloriesBurned: Int?
                let notes: String?
            }
            let body = FinishWorkoutRequest(
                durationSeconds: durationSeconds,
                caloriesBurned: caloriesBurned,
                notes: notes
            )
            let response: APIResponse<Workout> = try await network.request(
                endpoint: "\(AppConfig.Endpoints.workouts)/\(workout.id)",
                method: .PUT,
                body: body
            )
            activeWorkout = response.data
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadHistory() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let response: APIResponse<[Workout]> = try await network.request(
                endpoint: AppConfig.Endpoints.workouts
            )
            workoutHistory = response.data ?? []
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadTemplates() async {
        do {
            let response: APIResponse<[WorkoutTemplate]> = try await network.request(
                endpoint: AppConfig.Endpoints.workoutTemplates
            )
            templates = response.data ?? []
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Fetches a single template by ID. Use when editing to ensure exercises are loaded.
    func loadTemplate(id: String) async -> WorkoutTemplate? {
        do {
            let response: APIResponse<WorkoutTemplate> = try await network.request(
                endpoint: "\(AppConfig.Endpoints.workoutTemplates)/\(id)"
            )
            if let t = response.data, let idx = templates.firstIndex(where: { $0.id == id }) {
                templates[idx] = t
            }
            return response.data
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    func loadLastWorkout(templateId: String) async -> Workout? {
        do {
            let response: APIResponse<Workout> = try await network.request(
                endpoint: "\(AppConfig.Endpoints.workoutTemplates)/\(templateId)/last-workout"
            )
            return response.data
        } catch {
            return nil
        }
    }

    func createTemplate(name: String, exercises: [WorkoutTemplateExercise]) async {
        do {
            struct TemplateExerciseRequest: Encodable {
                let exerciseId: String
                let sets: Int
                let reps: Int?
                let weightKg: Double?
                let restSeconds: Int?
            }
            struct CreateTemplateRequest: Encodable {
                let name: String
                let exercises: [TemplateExerciseRequest]
            }
            let body = CreateTemplateRequest(
                name: name,
                exercises: exercises.map {
                    TemplateExerciseRequest(
                        exerciseId: $0.exerciseId,
                        sets: $0.sets,
                        reps: $0.reps,
                        weightKg: $0.weightKg,
                        restSeconds: $0.restSeconds
                    )
                }
            )
            let response: APIResponse<WorkoutTemplate> = try await network.request(
                endpoint: AppConfig.Endpoints.workoutTemplates,
                method: .POST,
                body: body
            )
            if let template = response.data {
                templates.insert(template, at: 0)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func updateTemplate(id: String, name: String, exercises: [WorkoutTemplateExercise]) async {
        do {
            struct TemplateExerciseRequest: Encodable {
                let exerciseId: String
                let sets: Int
                let reps: Int?
                let weightKg: Double?
                let restSeconds: Int?
            }
            struct UpdateTemplateRequest: Encodable {
                let name: String
                let exercises: [TemplateExerciseRequest]
            }
            let body = UpdateTemplateRequest(
                name: name,
                exercises: exercises.map {
                    TemplateExerciseRequest(
                        exerciseId: $0.exerciseId,
                        sets: $0.sets,
                        reps: $0.reps,
                        weightKg: $0.weightKg,
                        restSeconds: $0.restSeconds
                    )
                }
            )
            let response: APIResponse<WorkoutTemplate> = try await network.request(
                endpoint: "\(AppConfig.Endpoints.workoutTemplates)/\(id)",
                method: .PUT,
                body: body
            )
            if let updated = response.data, let index = templates.firstIndex(where: { $0.id == id }) {
                templates[index] = updated
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func deleteTemplate(id: String) async {
        do {
            try await network.request(
                endpoint: "\(AppConfig.Endpoints.workoutTemplates)/\(id)",
                method: .DELETE
            ) as Void
            templates.removeAll { $0.id == id }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadHeatmap() async {
        do {
            let response: APIResponse<[MuscleHeatmapStat]> = try await network.request(
                endpoint: "\(AppConfig.Endpoints.workouts)/stats/weekly"
            )
            heatmapStats = response.data ?? []
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadExerciseHistory(exerciseId: String) async {
        do {
            let response: APIResponse<[ExerciseHistoryPoint]> = try await network.request(
                endpoint: "\(AppConfig.Endpoints.exercises)/\(exerciseId)/history"
            )
            exerciseHistory = response.data ?? []
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadExercisePR(exerciseId: String) async {
        do {
            let response: APIResponse<ExercisePersonalRecord> = try await network.request(
                endpoint: "\(AppConfig.Endpoints.exercises)/\(exerciseId)/pr"
            )
            exercisePR = response.data
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func startRestTimer() {
        restTimerTask?.cancel()
        restTimerRemaining = restTimerSeconds
        isRestTimerActive = true
        restTimerTask = Task { [weak self] in
            guard let self else { return }
            while restTimerRemaining > 0 {
                try? await Task.sleep(for: .seconds(1))
                restTimerRemaining -= 1
            }
            isRestTimerActive = false
        }
    }
}
