import SwiftUI

struct MealSlotCard: View {
    let slot: MealSlotType
    let meals: [MealLog]
    let onAddTapped: () -> Void
    let onDeleteMeal: (MealLog) -> Void

    @State private var isExpanded = true

    private var totalCalories: Int {
        meals.reduce(0) { $0 + $1.nutrition.calories }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            if isExpanded {
                content
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.background)
                .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
        )
    }

    private var header: some View {
        Button {
            withAnimation(.spring(duration: 0.3)) {
                isExpanded.toggle()
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: slot.icon)
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .frame(width: 32)

                VStack(alignment: .leading, spacing: 2) {
                    Text(slot.displayName)
                        .font(.headline)
                        .foregroundStyle(.primary)

                    Text(meals.isEmpty ? "No items" : "\(meals.count) item\(meals.count == 1 ? "" : "s") · \(totalCalories) kcal")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.down")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .rotationEffect(.degrees(isExpanded ? 0 : -90))
            }
            .padding(16)
        }
        .buttonStyle(.plain)
    }

    private var content: some View {
        VStack(spacing: 0) {
            Divider()
                .padding(.horizontal, 16)

            if meals.isEmpty {
                emptyState
            } else {
                ForEach(meals) { meal in
                    MealItemRow(meal: meal, onDelete: { onDeleteMeal(meal) })
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                onDeleteMeal(meal)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                }
            }

            addButton
        }
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    private var emptyState: some View {
        Text("Tap + to log food")
            .font(.subheadline)
            .foregroundStyle(.tertiary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
    }

    private var addButton: some View {
        Button(action: onAddTapped) {
            HStack(spacing: 6) {
                Image(systemName: "plus.circle.fill")
                Text("Add Food")
                    .fontWeight(.medium)
            }
            .font(.subheadline)
            .foregroundStyle(.green)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
        }
    }
}

private struct MealItemRow: View {
    let meal: MealLog
    var onDelete: (() -> Void)?

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(meal.food.name)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)

                Text("\(Int(meal.servingSize))g")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("\(meal.nutrition.calories)")
                    .font(.subheadline.weight(.semibold).monospacedDigit())

                Text("kcal")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            if let onDelete {
                Button(role: .destructive) {
                    onDelete()
                } label: {
                    Image(systemName: "trash")
                        .font(.subheadline)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

#Preview {
    MealSlotCard(
        slot: .breakfast,
        meals: [],
        onAddTapped: {},
        onDeleteMeal: { _ in }
    )
    .padding()
}
