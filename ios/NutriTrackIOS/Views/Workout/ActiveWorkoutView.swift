import SwiftUI
import Combine

struct ActiveWorkoutView: View {
    @Bindable var vm: WorkoutViewModel
    let template: WorkoutTemplate?

    @Environment(\.dismiss) private var dismiss
    @State private var showAddExerciseChoice = false
    @State private var showExercisePicker = false
    @State private var activeExercises: [Exercise] = []
    @State private var setInputs: [String: SetInput] = [:]
    /// Grey placeholder text per set from last workout (e.g. "65" kg, "8" reps)
    @State private var lastWorkoutPlaceholders: [String: [Int: (weight: String, reps: String)]] = [:]
    @State private var expectedSetsPerExercise: [String: Int] = [:]
    @State private var elapsedSeconds: Int = 0
    @State private var showCancelAlert = false
    @State private var timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    struct SetInput {
        var reps: String = ""
        var weight: String = ""
    }

    private func setInputKey(_ exerciseId: String, _ setNum: Int) -> String { "\(exerciseId):\(setNum)" }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            workoutList
        }
        .navigationTitle(vm.activeWorkout?.name ?? "Active Workout")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Cancel") {
                    if !vm.activeSets.isEmpty {
                        showCancelAlert = true
                    } else {
                        dismiss()
                    }
                }
                .foregroundStyle(.secondary)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Finish") {
                    Task {
                        await vm.finishWorkout(durationSeconds: elapsedSeconds, caloriesBurned: nil, notes: nil)
                        dismiss()
                    }
                }
                .fontWeight(.semibold)
                .foregroundStyle(.green)
            }
        }
        .sheet(isPresented: $showAddExerciseChoice) {
            AddExerciseChoiceSheet(
                vm: vm,
                onAddFromRoutine: { template in
                    showAddExerciseChoice = false
                    applyTemplate(template)
                },
                onAddManually: {
                    showAddExerciseChoice = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        showExercisePicker = true
                    }
                }
            )
        }
        .sheet(isPresented: $showExercisePicker) {
            NavigationStack {
                ExercisePickerView(vm: vm) { exercise in
                    if !activeExercises.contains(exercise) {
                        activeExercises.append(exercise)
                    }
                    expectedSetsPerExercise[exercise.id] = expectedSetsPerExercise[exercise.id] ?? 3
                    showExercisePicker = false
                }
            }
        }
        .overlay(restTimerOverlay)
        .alert("Discard workout?", isPresented: $showCancelAlert) {
            Button("Keep Going", role: .cancel) {}
            Button("Discard", role: .destructive) {
                dismiss()
            }
        } message: {
            Text("You have logged sets. Discarding will not save this workout.")
        }
        .onAppear {
            hydrateExercises()
            if let template {
                applyTemplate(template)
            }
            updateElapsed()
        }
        .onReceive(timer) { _ in
            updateElapsed()
        }
    }

    private var header: some View {
        HStack {
            HStack(spacing: 12) {
                Image(systemName: "timer")
                    .font(.title2)
                    .foregroundStyle(.green)
                VStack(alignment: .leading, spacing: 2) {
                    Text(formatDuration(elapsedSeconds))
                        .font(.title2.monospacedDigit().weight(.bold))
                    Text("Elapsed")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Button {
                showAddExerciseChoice = true
            } label: {
                Label("Add Exercise", systemImage: "plus.circle.fill")
                    .labelStyle(.titleAndIcon)
                    .font(.subheadline.weight(.medium))
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
    }

    private var workoutList: some View {
        ScrollView {
            VStack(spacing: 16) {
                ForEach(activeExercises, id: \.id) { exercise in
                    exerciseCard(exercise)
                }

                if activeExercises.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "dumbbell.fill")
                            .font(.system(size: 36))
                            .foregroundStyle(.secondary)
                        Text("Add your first exercise")
                            .font(.headline)
                        Text("Tap “Add Exercise” to start logging your workout.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 40)
                }
            }
            .padding()
        }
    }

    private func exerciseCard(_ exercise: Exercise) -> some View {
        let loggedSets = vm.activeSets.filter { $0.exerciseId == exercise.id }
        let expectedSets = expectedSetsPerExercise[exercise.id] ?? template?.exercises.first(where: { $0.exerciseId == exercise.id })?.sets ?? 3
        let restSecs = template?.exercises.first(where: { $0.exerciseId == exercise.id })?.restSeconds

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(exercise.name)
                        .font(.headline.weight(.semibold))
                    Text(exercise.muscleGroup.displayName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if let last = loggedSets.last, last.isPersonalRecord {
                    Text("PR")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Color.orange, in: Capsule())
                }
            }

            VStack(spacing: 8) {
                ForEach(1...expectedSets, id: \.self) { setNum in
                    setRow(exercise: exercise, setNum: setNum, loggedSets: loggedSets, restSecs: restSecs)
                }
            }
        }
        .padding(16)
        .background(.background, in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color(.separator).opacity(0.5), lineWidth: 0.5)
        )
    }

    private func setRow(exercise: Exercise, setNum: Int, loggedSets: [WorkoutSet], restSecs: Int?) -> some View {
        let logged = loggedSets.first { $0.setNumber == setNum }
        let placeholder = lastWorkoutPlaceholders[exercise.id]?[setNum]
        let key = setInputKey(exercise.id, setNum)
        let input = setInputs[key] ?? SetInput()

        return Group {
            if let logged {
                HStack {
                    Text("Set \(setNum)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(width: 44, alignment: .leading)
                    Spacer()
                    Text(setDescription(logged))
                        .font(.subheadline.monospacedDigit().weight(.medium))
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 12)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10))
            } else {
                HStack(spacing: 10) {
                    Text("Set \(setNum)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(width: 44, alignment: .leading)

                    TextField("Weight (kg)", text: Binding(
                        get: { input.weight },
                        set: { newVal in
                            var inp = setInputs[key] ?? SetInput()
                            inp.weight = newVal
                            setInputs[key] = inp
                        }
                    ), prompt: Text(placeholder?.weight ?? "kg").foregroundStyle(.tertiary))
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 80)

                    TextField("Reps", text: Binding(
                        get: { input.reps },
                        set: { newVal in
                            var inp = setInputs[key] ?? SetInput()
                            inp.reps = newVal
                            setInputs[key] = inp
                        }
                    ), prompt: Text(placeholder?.reps ?? "reps").foregroundStyle(.tertiary))
                    .keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 56)

                    Button {
                        Task {
                            await vm.addSet(
                                workoutId: vm.activeWorkout?.id ?? "",
                                exerciseId: exercise.id,
                                setNumber: setNum,
                                reps: Int(input.reps),
                                weightKg: Double(input.weight),
                                durationSeconds: nil,
                                distanceKm: nil,
                                isWarmup: false,
                                restSeconds: restSecs
                            )
                            setInputs[key] = SetInput()
                        }
                    } label: {
                        Text("Log")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.green)
                    .disabled(vm.activeWorkout?.id == nil)
                }
                .padding(.vertical, 6)
            }
        }
    }

    /// Compact bottom bar rest timer (replaces modal overlay)
    private var restTimerOverlay: some View {
        Group {
            if vm.isRestTimerActive {
                VStack {
                    Spacer()
                    HStack(spacing: 16) {
                        Image(systemName: "pause.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.green)
                        Text("\(vm.restTimerRemaining)s rest")
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                        Spacer()
                        Button("Skip") {
                            vm.isRestTimerActive = false
                        }
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.green)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 14)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                }
                .allowsHitTesting(true)
            }
        }
    }

    private func hydrateExercises() {
        let unique = Dictionary(grouping: vm.activeSets, by: { $0.exerciseId }).keys
        let existing = vm.activeSets.compactMap { $0.exercise }.reduce(into: [String: Exercise]()) { dict, exercise in
            dict[exercise.id] = exercise
        }
        activeExercises = unique.compactMap { existing[$0] }
    }

    private func applyTemplate(_ template: WorkoutTemplate) {
        let templateExercises = template.exercises
        Task {
            await vm.loadExercises()
            let exerciseMap = Dictionary(uniqueKeysWithValues: vm.exercises.map { ($0.id, $0) })
            for te in templateExercises {
                if let exercise = exerciseMap[te.exerciseId] {
                    if !activeExercises.contains(exercise) {
                        activeExercises.append(exercise)
                    }
                    expectedSetsPerExercise[exercise.id] = te.sets
                }
            }
            if let last = await vm.loadLastWorkout(templateId: template.id), let sets = last.sets {
                let byExercise = Dictionary(grouping: sets, by: { $0.exerciseId })
                for (exerciseId, exerciseSets) in byExercise {
                    var placeholders: [Int: (weight: String, reps: String)] = [:]
                    for s in exerciseSets.sorted(by: { $0.setNumber < $1.setNumber }) {
                        let w = s.weightKg.map { String(format: "%.1f", $0) } ?? ""
                        let r = s.reps.map { String($0) } ?? ""
                        placeholders[s.setNumber] = (w, r)
                    }
                    if !placeholders.isEmpty {
                        lastWorkoutPlaceholders[exerciseId] = placeholders
                    }
                }
            }
        }
    }

    private func updateElapsed() {
        guard let start = vm.activeWorkout?.startedAt else { return }
        let formatter = ISO8601DateFormatter()
        if let date = formatter.date(from: start) {
            elapsedSeconds = max(Int(Date().timeIntervalSince(date)), 0)
        }
    }

    private func setDescription(_ set: WorkoutSet) -> String {
        if let weight = set.weightKg, let reps = set.reps {
            return String(format: "%.1fkg x %d", weight, reps)
        }
        if let duration = set.durationSeconds {
            return "\(duration)s"
        }
        if let distance = set.distanceKm {
            return String(format: "%.2f km", distance)
        }
        return "Set"
    }

    private func formatDuration(_ seconds: Int) -> String {
        let minutes = seconds / 60
        let hours = minutes / 60
        let remainingMinutes = minutes % 60
        let remainingSeconds = seconds % 60
        if hours > 0 {
            return String(format: "%dh %02dm", hours, remainingMinutes)
        }
        return String(format: "%dm %02ds", remainingMinutes, remainingSeconds)
    }
}
