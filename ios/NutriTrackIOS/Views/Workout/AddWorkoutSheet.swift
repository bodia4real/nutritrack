import SwiftUI

struct AddWorkoutSheet: View {
    @Bindable var vm: WorkoutViewModel
    let onStartEmpty: (String?) -> Void
    let onStartWithTemplate: (WorkoutTemplate, String?) -> Void
    let onNewRoutine: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var workoutName = ""

    var body: some View {
        VStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 2.5)
                .fill(.secondary.opacity(0.3))
                .frame(width: 36, height: 5)
                .padding(.top, 8)
                .padding(.bottom, 16)

            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Workout name (optional)")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                    TextField("e.g. Morning Push", text: $workoutName)
                        .textFieldStyle(.roundedBorder)
                }

                Text("Start Workout")
                    .font(.headline)
                    .foregroundStyle(.secondary)

                Button {
                    dismiss()
                    onStartEmpty(workoutName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : workoutName)
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.green)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Start empty")
                                .font(.subheadline.weight(.semibold))
                            Text("Add exercises as you go")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .padding()
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.primary)

                if !vm.templates.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Or use a routine")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)

                        ForEach(vm.templates) { template in
                            Button {
                                dismiss()
                                let name = workoutName.trimmingCharacters(in: .whitespacesAndNewlines)
                                onStartWithTemplate(template, name.isEmpty ? nil : name)
                            } label: {
                                HStack(spacing: 14) {
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(Color.green.opacity(0.15))
                                        .frame(width: 40, height: 40)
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
                                .padding()
                                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(.primary)
                        }
                    }
                }

                Divider()
                    .padding(.vertical, 4)

                Button {
                    dismiss()
                    onNewRoutine()
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: "list.bullet.rectangle")
                            .font(.title2)
                            .foregroundStyle(.green)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("New routine")
                                .font(.subheadline.weight(.semibold))
                            Text("Create a reusable workout template")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .padding()
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.primary)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)

            Spacer(minLength: 0)
        }
        .background(.ultraThinMaterial)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.hidden)
    }
}
