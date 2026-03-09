import SwiftUI

struct WorkoutTemplateEditorView: View {
    @Bindable var vm: WorkoutViewModel
    let template: WorkoutTemplate?

    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var exercises: [WorkoutTemplateExercise] = []
    @State private var showExercisePicker = false
    @State private var showRestPickerFor: WorkoutTemplateExercise?

    var body: some View {
        List {
            Section("Template Name") {
                TextField("Push Day", text: $name)
            }

            Section("Exercises") {
                if exercises.isEmpty {
                    Text("Add exercises to this routine.")
                        .foregroundStyle(.secondary)
                }

                ForEach(exercises) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.exerciseName ?? exerciseName(for: item.exerciseId))
                                    .font(.subheadline.weight(.semibold))
                                HStack(spacing: 12) {
                                    Stepper("\(item.sets) sets", value: setsBinding(for: item), in: 1...10)
                                        .font(.caption)
                                    Button {
                                        showRestPickerFor = item
                                    } label: {
                                        HStack(spacing: 4) {
                                            Text("Rest:")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                            Text("\((item.restSeconds ?? 0) / 60)m \((item.restSeconds ?? 0) % 60)s")
                                                .font(.caption.weight(.medium))
                                                .foregroundStyle(.green)
                                        }
                                    }
                                }
                            }
                            Spacer()
                            Button(role: .destructive) {
                                exercises.removeAll { $0.exerciseId == item.exerciseId }
                            } label: {
                                Image(systemName: "trash")
                            }
                        }
                    }
                }

                Button {
                    showExercisePicker = true
                } label: {
                    Label("Add Exercise", systemImage: "plus.circle")
                }
            }
        }
        .navigationTitle(template == nil ? "New Routine" : "Edit Routine")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Save") {
                    Task { await save() }
                }
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || exercises.isEmpty)
            }
        }
        .task {
            await vm.loadExercises()
            if let template {
                // Fetch fresh template by ID to avoid exercises being empty when editing
                if let fresh = await vm.loadTemplate(id: template.id) {
                    name = fresh.name
                    exercises = fresh.exercises
                } else {
                    name = template.name
                    exercises = template.exercises
                }
            }
        }
        .sheet(item: $showRestPickerFor) { item in
            VStack(spacing: 20) {
                Text("Rest after exercise")
                    .font(.headline)
                RestDurationPicker(totalSeconds: restSecondsBinding(for: item))
                Button("Done") {
                    showRestPickerFor = nil
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
            }
            .padding()
            .presentationDetents([.height(280)])
        }
        .sheet(isPresented: $showExercisePicker) {
            NavigationStack {
                ExercisePickerView(vm: vm) { exercise in
                    if exercises.contains(where: { $0.exerciseId == exercise.id }) {
                        showExercisePicker = false
                        return
                    }
                    exercises.append(
                        WorkoutTemplateExercise(
                            exerciseId: exercise.id,
                            exerciseName: exercise.name,
                            sets: 3,
                            reps: 10,
                            weightKg: nil
                        )
                    )
                    showExercisePicker = false
                }
            }
        }
    }

    private func save() async {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if let template {
            await vm.updateTemplate(id: template.id, name: trimmed, exercises: exercises)
        } else {
            await vm.createTemplate(name: trimmed, exercises: exercises)
        }
        dismiss()
    }

    private func exerciseName(for id: String) -> String {
        vm.exercises.first(where: { $0.id == id })?.name ?? "Exercise"
    }

    private func setsBinding(for item: WorkoutTemplateExercise) -> Binding<Int> {
        Binding(
            get: { item.sets },
            set: { newVal in
                if let i = exercises.firstIndex(where: { $0.exerciseId == item.exerciseId }) {
                    exercises[i].sets = newVal
                }
            }
        )
    }

    private func restBinding(for item: WorkoutTemplateExercise) -> Binding<Int> {
        Binding(
            get: { item.restSeconds ?? 0 },
            set: { newVal in
                if let i = exercises.firstIndex(where: { $0.exerciseId == item.exerciseId }) {
                    exercises[i].restSeconds = newVal == 0 ? nil : newVal
                }
            }
        )
    }

    private func restSecondsBinding(for item: WorkoutTemplateExercise) -> Binding<Int> {
        Binding(
            get: { item.restSeconds ?? 0 },
            set: { newVal in
                if let i = exercises.firstIndex(where: { $0.exerciseId == item.exerciseId }) {
                    exercises[i].restSeconds = newVal
                }
            }
        )
    }
}

struct WorkoutTemplatesListView: View {
    @Bindable var vm: WorkoutViewModel

    var body: some View {
        List {
            if vm.templates.isEmpty {
                Text("No routines yet.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(vm.templates) { template in
                    NavigationLink {
                        WorkoutTemplateEditorView(vm: vm, template: template)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(template.name)
                                .font(.subheadline.weight(.semibold))
                            Text("\(template.exercises.count) exercises")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("Routines")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    WorkoutTemplateEditorView(vm: vm, template: nil)
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .task { await vm.loadTemplates() }
    }
}
