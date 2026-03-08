import SwiftUI

struct CalorieBarView: View {
    let consumed: Int
    let target: Int
    let remaining: Int
    let excess: Int

    private var progress: Double {
        guard target > 0 else { return 0 }
        return Double(consumed) / Double(target)
    }

    private var barProgress: Double {
        min(progress, 1.0)
    }

    private var barColor: Color {
        if excess > 0 { return .orange }
        switch barProgress {
        case 0..<0.5: return .green
        case 0.5..<0.85: return .yellow
        case 0.85..<1.0: return .orange
        default: return .green
        }
    }

    var body: some View {
        VStack(spacing: 20) {
            VStack(spacing: 6) {
                Text("\(consumed)")
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .contentTransition(.numericText())
                    .foregroundStyle(.primary)

                HStack(spacing: 6) {
                    Text("of \(target) kcal")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    if excess > 0 {
                        Text("•")
                            .foregroundStyle(.tertiary)
                        Text("+\(excess) over")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.orange)
                    } else {
                        Text("•")
                            .foregroundStyle(.tertiary)
                        Text("\(remaining) left")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .frame(maxWidth: .infinity)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(.quaternary)

                    if excess > 0 {
                        let total = min(progress, 1.5)
                        let targetFraction = 1.0 / total
                        let excessFraction = (total - 1.0) / total
                        HStack(spacing: 0) {
                            Capsule()
                                .fill(barColor.gradient)
                                .frame(width: geo.size.width * targetFraction, height: 10)
                            Capsule()
                                .fill(Color.orange.opacity(0.6).gradient)
                                .frame(width: geo.size.width * excessFraction, height: 10)
                        }
                    } else {
                        Capsule()
                            .fill(barColor.gradient)
                            .frame(width: geo.size.width * barProgress, height: 10)
                    }
                }
                .animation(.spring(duration: 0.6), value: progress)
            }
            .frame(height: 10)
        }
        .padding(.vertical, 24)
        .padding(.horizontal, 20)
    }
}

#Preview("Under target") {
    CalorieBarView(consumed: 1450, target: 2100, remaining: 650, excess: 0)
        .padding()
}

#Preview("Over target") {
    CalorieBarView(consumed: 2527, target: 2353, remaining: 0, excess: 174)
        .padding()
}
