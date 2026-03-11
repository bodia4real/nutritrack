import SwiftUI

struct TargetsReviewView: View {
    @Bindable var vm: OnboardingViewModel
    @State private var isEditing = false

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Text("Your Targets")
                        .font(.title.bold())

                    Text("Based on your profile, we recommend")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 24)

                calorieCard
                macroCards

                Button {
                    withAnimation(.spring(duration: 0.3)) {
                        isEditing.toggle()
                    }
                } label: {
                    Label(
                        isEditing ? "Done Editing" : "Adjust Targets",
                        systemImage: isEditing ? "checkmark.circle" : "slider.horizontal.3"
                    )
                    .font(.subheadline.weight(.medium))
                }
                .tint(.green)

                if isEditing {
                    editForm
                }

                if let error = vm.errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
            .padding(.horizontal, 24)
        }
    }

    private var calorieCard: some View {
        VStack(spacing: 8) {
            Image(systemName: "flame.fill")
                .font(.largeTitle)
                .foregroundStyle(.orange.gradient)

            Text("\(vm.targetCalories)")
                .font(.system(size: 48, weight: .bold, design: .rounded))

            Text("Daily Calories")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(.background)
                .shadow(color: .black.opacity(0.05), radius: 10, y: 4)
        )
    }

    private var macroCards: some View {
        HStack(spacing: 12) {
            MacroTargetCard(
                name: "Protein",
                grams: vm.targetProtein,
                color: .blue,
                icon: "p.circle.fill"
            )

            MacroTargetCard(
                name: "Carbs",
                grams: vm.targetCarbs,
                color: .orange,
                icon: "c.circle.fill"
            )

            MacroTargetCard(
                name: "Fat",
                grams: vm.targetFat,
                color: .purple,
                icon: "f.circle.fill"
            )
        }
    }

    private var editForm: some View {
        VStack(spacing: 12) {
            TargetStepper(label: "Calories", value: $vm.targetCalories, step: 50, unit: "kcal")
            TargetStepper(label: "Protein", value: $vm.targetProtein, step: 5, unit: "g")
            TargetStepper(label: "Carbs", value: $vm.targetCarbs, step: 5, unit: "g")
            TargetStepper(label: "Fat", value: $vm.targetFat, step: 5, unit: "g")
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.tertiarySystemFill))
        )
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

private struct MacroTargetCard: View {
    let name: String
    let grams: Int
    let color: Color
    let icon: String

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)

            Text("\(grams)g")
                .font(.title3.bold().monospacedDigit())

            Text(name)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(.background)
                .shadow(color: .black.opacity(0.04), radius: 6, y: 2)
        )
    }
}

private struct TargetStepper: View {
    let label: String
    @Binding var value: Int
    let step: Int
    let unit: String

    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)

            Spacer()

            HStack(spacing: 12) {
                Button { value = max(0, value - step) } label: {
                    Image(systemName: "minus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }

                Text("\(value) \(unit)")
                    .font(.subheadline.weight(.medium).monospacedDigit())
                    .frame(minWidth: 80)

                Button { value += step } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.green)
                }
            }
        }
    }
}

#Preview {
    TargetsReviewView(vm: {
        let vm = OnboardingViewModel()
        vm.targetCalories = 2100
        vm.targetProtein = 160
        vm.targetCarbs = 210
        vm.targetFat = 70
        return vm
    }())
}
