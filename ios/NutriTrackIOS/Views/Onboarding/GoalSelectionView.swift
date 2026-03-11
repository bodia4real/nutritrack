import SwiftUI

struct GoalSelectionView: View {
    @Bindable var vm: OnboardingViewModel

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Text("What's your goal?")
                        .font(.title.bold())

                    Text("This helps us create the right plan for you")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 24)

                VStack(spacing: 16) {
                    GoalCard(
                        title: "Lose Weight",
                        subtitle: "Reduce body fat while maintaining muscle mass",
                        icon: "flame.fill",
                        color: .orange,
                        isSelected: vm.goal == .loseWeight
                    ) {
                        withAnimation(.spring(duration: 0.3)) {
                            vm.goal = .loseWeight
                        }
                    }

                    GoalCard(
                        title: "Build Muscle",
                        subtitle: "Gain lean muscle with a structured surplus",
                        icon: "dumbbell.fill",
                        color: .blue,
                        isSelected: vm.goal == .buildMuscle
                    ) {
                        withAnimation(.spring(duration: 0.3)) {
                            vm.goal = .buildMuscle
                        }
                    }
                }
                .padding(.horizontal, 24)
            }
        }
    }
}

private struct GoalCard: View {
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(color.opacity(0.15))
                        .frame(width: 56, height: 56)

                    Image(systemName: icon)
                        .font(.title2)
                        .foregroundStyle(color)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.primary)

                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(isSelected ? color : Color.gray.opacity(0.4))
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(.background)
                    .shadow(color: isSelected ? color.opacity(0.2) : .clear, radius: 8, y: 4)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? color : .clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    GoalSelectionView(vm: OnboardingViewModel())
}
