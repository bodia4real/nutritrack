import SwiftUI

struct BodyStatsView: View {
    @Bindable var vm: OnboardingViewModel

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Text("About You")
                        .font(.title.bold())

                    Text("We'll use this to calculate your targets")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 24)

                VStack(spacing: 16) {
                    StatField(
                        label: "Age",
                        placeholder: "25",
                        value: $vm.age,
                        unit: "years",
                        icon: "calendar"
                    )

                    StatField(
                        label: "Weight",
                        placeholder: "70",
                        value: $vm.weight,
                        unit: "kg",
                        icon: "scalemass"
                    )

                    StatField(
                        label: "Height",
                        placeholder: "170",
                        value: $vm.height,
                        unit: "cm",
                        icon: "ruler"
                    )

                    activityLevelPicker
                }
                .padding(.horizontal, 24)
            }
        }
    }

    private var activityLevelPicker: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Activity Level", systemImage: "figure.run")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)

            ForEach(ActivityLevel.allCases, id: \.self) { level in
                Button {
                    withAnimation(.spring(duration: 0.2)) {
                        vm.activityLevel = level
                    }
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(level.displayName)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.primary)

                            Text(level.description)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        let isActive = vm.activityLevel == level
                        Image(systemName: isActive ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(isActive ? Color.green : Color.gray.opacity(0.4))
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(vm.activityLevel == level ? Color.green.opacity(0.08) : Color(.tertiarySystemFill))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(vm.activityLevel == level ? Color.green.opacity(0.3) : Color.clear, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct StatField: View {
    let label: String
    let placeholder: String
    @Binding var value: String
    let unit: String
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(label, systemImage: icon)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)

            HStack {
                TextField(placeholder, text: $value)
                    .keyboardType(.decimalPad)
                    .font(.title3.weight(.medium))

                Text(unit)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .background(.ultraThinMaterial, in: .rect(cornerRadius: 12))
        }
    }
}

#Preview {
    BodyStatsView(vm: OnboardingViewModel())
}
