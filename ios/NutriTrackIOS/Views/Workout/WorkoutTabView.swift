import SwiftUI

struct WorkoutTabView: View {
    @State private var vm = WorkoutViewModel()
    @State private var showActiveWorkout = false
    @State private var pendingTemplate: WorkoutTemplate?
    @State private var showAddSheet = false
    @State private var showNewRoutine = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                startWorkoutCard
                templatesSection
                recentWorkoutsSection
                heatmapSection
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .navigationTitle("Workout")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAddSheet = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showAddSheet) {
            AddWorkoutSheet(
                vm: vm,
                onStartEmpty: { name in
                    Task {
                        await vm.startWorkout(name: name)
                        pendingTemplate = nil
                        showActiveWorkout = true
                    }
                },
                onStartWithTemplate: { template, customName in
                    Task {
                        await vm.startWorkout(name: customName ?? template.name)
                        pendingTemplate = template
                        showActiveWorkout = true
                    }
                },
                onNewRoutine: {
                    showNewRoutine = true
                }
            )
        }
        .sheet(isPresented: $showNewRoutine) {
            NavigationStack {
                WorkoutTemplateEditorView(vm: vm, template: nil)
            }
        }
        .background(Color(.systemGroupedBackground))
        .task {
            await vm.loadTemplates()
            await vm.loadHistory()
            await vm.loadHeatmap()
        }
        .fullScreenCover(isPresented: $showActiveWorkout) {
            NavigationStack {
                ActiveWorkoutView(vm: vm, template: pendingTemplate)
            }
        }
    }

    private var startWorkoutCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Start Workout")
                        .font(.title2.weight(.bold))
                    Text("Pick a routine or start empty")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            Button {
                Task {
                    await vm.startWorkout()
                    pendingTemplate = nil
                    showActiveWorkout = true
                }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                    Text("Empty Workout")
                        .fontWeight(.semibold)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .padding()
                .background(Color.green.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)
            .foregroundStyle(.primary)

            if !vm.templates.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Or use a routine")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)

                    ForEach(vm.templates.prefix(4)) { template in
                        Button {
                            Task {
                                await vm.startWorkout(name: template.name)
                                pendingTemplate = template
                                showActiveWorkout = true
                            }
                        } label: {
                            WorkoutTemplateRow(template: template)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding()
        .background(.background, in: RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.06), radius: 12, y: 4)
    }

    private var templatesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("My Routines")
                    .font(.headline)
                Spacer()
                NavigationLink("Manage") {
                    WorkoutTemplatesListView(vm: vm)
                }
                .font(.subheadline)
            }

            if vm.templates.isEmpty {
                Text("Create routines like Push Day, Pull Day, or Legs to quickly start workouts with your exercises pre-loaded.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                VStack(spacing: 10) {
                    ForEach(vm.templates.prefix(3)) { template in
                        NavigationLink {
                            WorkoutTemplateEditorView(vm: vm, template: template)
                        } label: {
                            WorkoutTemplateRow(template: template)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding()
        .background(.background, in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
    }

    private var recentWorkoutsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recent Workouts")
                    .font(.headline)
                Spacer()
                NavigationLink("History") {
                    WorkoutHistoryView(vm: vm)
                }
                .font(.subheadline)
            }

            if vm.workoutHistory.isEmpty {
                Text("No workouts yet. Start your first session today.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 10) {
                    ForEach(vm.workoutHistory.prefix(5)) { workout in
                        NavigationLink {
                            WorkoutHistoryDetailView(workoutId: workout.id, vm: vm)
                        } label: {
                            WorkoutHistoryRow(workout: workout)
                        }
                    }
                }
            }
        }
        .padding()
        .background(.background, in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.05), radius: 8, y: 2)
    }

    private var heatmapSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Muscle Heatmap (Last 7 Days)")
                .font(.headline)

            MuscleHeatmapView(stats: vm.heatmapStats)
        }
        .padding()
        .background(.background, in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.05), radius: 8, y: 2)
    }
}

private struct WorkoutTemplateRow: View {
    let template: WorkoutTemplate

    var body: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.green.opacity(0.15))
                .frame(width: 44, height: 44)
                .overlay {
                    Image(systemName: "dumbbell.fill")
                        .font(.body)
                        .foregroundStyle(.green)
                }
            VStack(alignment: .leading, spacing: 2) {
                Text(template.name)
                    .font(.subheadline.weight(.semibold))
                Text("\(template.exercises.count) exercises")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
    }
}

private struct MuscleHeatmapView: View {
    let stats: [MuscleHeatmapStat]

    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(MuscleGroup.allCases, id: \.self) { group in
                let count = stats.first(where: { $0.muscleGroup == group })?.setCount ?? 0
                HStack {
                    Circle()
                        .fill(color(for: count))
                        .frame(width: 10, height: 10)
                    Text(group.displayName)
                        .font(.caption)
                    Spacer()
                    Text("\(count)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                .padding(8)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10))
            }
        }
    }

    private func color(for count: Int) -> Color {
        switch count {
        case 0: return .gray.opacity(0.3)
        case 1: return .green.opacity(0.4)
        case 2: return .green.opacity(0.6)
        default: return .green
        }
    }
}
