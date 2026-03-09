import SwiftUI

struct ExerciseProgressView: View {
    @Bindable var vm: WorkoutViewModel
    let exercise: Exercise

    var body: some View {
        List {
            Section("Personal Record") {
                if let pr = vm.exercisePR {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Best Volume: \(String(format: "%.1f", pr.bestVolume))")
                        Text("Best Weight: \(String(format: "%.1f", pr.bestWeight)) kg")
                        Text("Best Distance: \(String(format: "%.2f", pr.bestDistance)) km")
                        Text("Best Duration: \(pr.bestDuration)s")
                    }
                    .font(.caption)
                } else {
                    Text("No PR data yet.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section("Progress History") {
                if vm.exerciseHistory.isEmpty {
                    Text("No history yet.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(vm.exerciseHistory, id: \.date) { point in
                        HStack {
                            Text(point.date)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(String(format: "%.1f", point.bestWeight))
                                .font(.caption.monospacedDigit())
                            Text("kg")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await vm.loadExerciseHistory(exerciseId: exercise.id)
            await vm.loadExercisePR(exerciseId: exercise.id)
        }
    }
}
