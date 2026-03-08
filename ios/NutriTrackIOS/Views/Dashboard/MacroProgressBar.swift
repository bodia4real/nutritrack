import SwiftUI

struct MacroProgressBar: View {
    let name: String
    let current: Int
    let target: Int
    let color: Color
    let unit: String

    private var progress: Double {
        guard target > 0 else { return 0 }
        return Double(current) / Double(target)
    }

    private var barProgress: Double {
        min(progress, 1.0)
    }

    private var excess: Int {
        max(current - target, 0)
    }

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text(name)
                    .font(.subheadline.weight(.medium))

                Spacer()

                if excess > 0 {
                    Text("\(target)\(unit) + \(excess) over")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.orange)
                } else {
                    Text("\(current) / \(target)\(unit)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(.quaternary)
                        .frame(height: 8)

                    if excess > 0 {
                        let total = min(progress, 2.0)
                        let targetFraction = 1.0 / total
                        let excessFraction = (total - 1.0) / total
                        HStack(spacing: 0) {
                            Capsule()
                                .fill(color.gradient)
                                .frame(width: geo.size.width * targetFraction, height: 8)
                            Capsule()
                                .fill(Color.orange.opacity(0.7).gradient)
                                .frame(width: geo.size.width * excessFraction, height: 8)
                        }
                        .animation(.spring(duration: 0.6), value: progress)
                    } else {
                        Capsule()
                            .fill(color.gradient)
                            .frame(width: geo.size.width * barProgress, height: 8)
                            .animation(.spring(duration: 0.6), value: progress)
                    }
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
