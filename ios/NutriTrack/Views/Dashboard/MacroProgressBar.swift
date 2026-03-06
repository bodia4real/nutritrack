import SwiftUI

struct MacroProgressBar: View {
    let name: String
    let current: Int
    let target: Int
    let color: Color
    let unit: String

    private var progress: Double {
        guard target > 0 else { return 0 }
        return min(Double(current) / Double(target), 1.0)
    }

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text(name)
                    .font(.subheadline.weight(.medium))

                Spacer()

                Text("\(current) / \(target)\(unit)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(.quaternary)
                        .frame(height: 8)

                    Capsule()
                        .fill(color.gradient)
                        .frame(width: geo.size.width * progress, height: 8)
                        .animation(.spring(duration: 0.6), value: progress)
                }
            }
            .frame(height: 8)
        }
    }
}

struct MacroProgressGroup: View {
    let totals: DailyTotals
    let targets: Targets

    var body: some View {
        VStack(spacing: 14) {
            MacroProgressBar(
                name: "Protein",
                current: totals.proteinInt,
                target: targets.protein,
                color: .blue,
                unit: "g"
            )

            MacroProgressBar(
                name: "Carbs",
                current: totals.carbsInt,
                target: targets.carbs,
                color: .orange,
                unit: "g"
            )

            MacroProgressBar(
                name: "Fat",
                current: totals.fatInt,
                target: targets.fat,
                color: .purple,
                unit: "g"
            )
        }
    }
}

#Preview {
    MacroProgressGroup(
        totals: DailyTotals(date: "", calories: 1400, protein: 120, carbs: 150, fat: 45, mealBreakdown: nil),
        targets: Targets(calories: 2100, protein: 160, carbs: 210, fat: 70)
    )
    .padding()
}
