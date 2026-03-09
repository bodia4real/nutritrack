import SwiftUI

struct ExercisePickerView: View {
    @Bindable var vm: WorkoutViewModel
    var onSelect: (Exercise) -> Void

    @State private var searchText = ""
    @State private var selectedMuscle: MuscleGroup?

    var body: some View {
        List {
            Section {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        muscleChip(title: "All", isSelected: selectedMuscle == nil) {
                            selectedMuscle = nil
                        }
                        ForEach(MuscleGroup.allCases, id: \.self) { muscle in
                            muscleChip(title: muscle.displayName, isSelected: selectedMuscle == muscle) {
                                selectedMuscle = muscle
                            }
                        }
                    }
                    .padding(.vertical, 6)
                }
            }

            Section {
                ForEach(filteredExercises) { exercise in
                    Button {
                        onSelect(exercise)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(exercise.name)
                                    .foregroundStyle(.primary)
                                Text(exercise.muscleGroup.displayName)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "plus.circle.fill")
                                .foregroundStyle(.green)
                        }
                    }
                }
            }
        }
        .navigationTitle("Add Exercise")
        .searchable(text: $searchText, prompt: "Search exercises")
        .task { await vm.loadExercises() }
        .onChange(of: searchText) { _, _ in
            Task { await vm.loadExercises(query: searchText, muscle: selectedMuscle) }
        }
        .onChange(of: selectedMuscle) { _, _ in
            Task { await vm.loadExercises(query: searchText, muscle: selectedMuscle) }
        }
    }

    private var filteredExercises: [Exercise] {
        if searchText.isEmpty && selectedMuscle == nil {
            return vm.exercises
        }
        return vm.exercises.filter { exercise in
            let matchesSearch = searchText.isEmpty || exercise.name.localizedCaseInsensitiveContains(searchText)
            let matchesMuscle = selectedMuscle == nil || exercise.muscleGroup == selectedMuscle
            return matchesSearch && matchesMuscle
        }
    }

    private func muscleChip(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(isSelected ? Color.green.opacity(0.2) : Color(.secondarySystemGroupedBackground))
                .foregroundStyle(isSelected ? .green : .secondary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
