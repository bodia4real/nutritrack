import SwiftUI

struct WorkoutHistoryView: View {
    @Bindable var vm: WorkoutViewModel
    @State private var showAddPastWorkout = false
    @State private var showActiveWorkout = false

    var body: some View {
        List {
            if vm.workoutHistory.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "calendar")
                        .font(.system(size: 36))
                        .foregroundStyle(.secondary)
                    Text("No workout history yet")
                        .font(.headline)
                    Text("Complete a workout or add one you did in the past.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
                .listRowBackground(Color.clear)
            } else {
                ForEach(vm.workoutHistory) { workout in
                    NavigationLink {
                        WorkoutHistoryDetailView(workoutId: workout.id, vm: vm)
                    } label: {
                        WorkoutHistoryRow(workout: workout)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            Task { await vm.deleteWorkout(id: workout.id) }
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
            }
        }
        .navigationTitle("Workout History")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAddPastWorkout = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .task { await vm.loadHistory() }
        .sheet(isPresented: $showAddPastWorkout) {
            AddPastWorkoutSheet(vm: vm) {
                showAddPastWorkout = false
                showActiveWorkout = true
            }
        }
        .fullScreenCover(isPresented: $showActiveWorkout) {
            NavigationStack {
                ActiveWorkoutView(vm: vm, template: nil)
            }
        }
        .onChange(of: showActiveWorkout) { _, isShowing in
            if !isShowing {
                Task { await vm.loadHistory() }
            }
        }
    }
}

struct AddPastWorkoutSheet: View {
    @Bindable var vm: WorkoutViewModel
    let onCreated: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var selectedDate = Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()

    var body: some View {
        NavigationStack {
            Form {
                Section("Workout Details") {
                    TextField("Workout name", text: $name)
                    DatePicker("Date", selection: $selectedDate, displayedComponents: .date)
                }
            }
            .navigationTitle("Add Past Workout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        Task {
                            await vm.startWorkout(
                                name: name.isEmpty ? nil : name,
                                startedAt: selectedDate
                            )
                            onCreated()
                        }
                    }
                }
            }
        }
    }
}

struct WorkoutHistoryDetailView: View {
    let workoutId: String
    @Bindable var vm: WorkoutViewModel
    @State private var workout: Workout?
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var showDeleteAlert = false
    @Environment(\.dismiss) private var dismiss

    private let network = NetworkManager.shared

    var body: some View {
        Group {
            if isLoading {
                ProgressView("Loading workout...")
            } else if let workout {
                List {
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(workout.name ?? "Workout")
                                .font(.headline)
                            Text(workout.startedAt.prefix(10))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if let duration = workout.durationSeconds {
                                Text("Duration: \(formatDuration(duration))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    Section("Sets") {
                        ForEach(workout.sets ?? []) { set in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(set.exercise?.name ?? "Exercise")
                                    .font(.subheadline.weight(.semibold))
                                Text(setDescription(set))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(role: .destructive) {
                            showDeleteAlert = true
                        } label: {
                            Image(systemName: "trash")
                        }
                    }
                }
                .alert("Delete Workout?", isPresented: $showDeleteAlert) {
                    Button("Cancel", role: .cancel) {}
                    Button("Delete", role: .destructive) {
                        Task {
                            await vm.deleteWorkout(id: workoutId)
                            dismiss()
                        }
                    }
                } message: {
                    Text("This cannot be undone.")
                }
            } else if let errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
            }
        }
        .navigationTitle("Workout Detail")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
    }

    private func load() async {
        do {
            let response: APIResponse<Workout> = try await network.request(
                endpoint: "\(AppConfig.Endpoints.workouts)/\(workoutId)"
            )
            workout = response.data
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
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
        if hours > 0 {
            return "\(hours)h \(minutes % 60)m"
        }
        return "\(minutes)m"
    }
}

struct WorkoutHistoryRow: View {
    let workout: Workout

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(workout.name ?? "Workout")
                    .font(.subheadline.weight(.semibold))
                Text(workout.startedAt.prefix(10))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if let duration = workout.durationSeconds {
                Text(formatDuration(duration))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Image(systemName: "chevron.right")
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 6)
    }

    private func formatDuration(_ seconds: Int) -> String {
        let minutes = seconds / 60
        let hours = minutes / 60
        if hours > 0 {
            return "\(hours)h \(minutes % 60)m"
        }
        return "\(minutes)m"
    }
}
