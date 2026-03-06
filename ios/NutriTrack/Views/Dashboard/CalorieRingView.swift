import SwiftUI

struct CalorieRingView: View {
    let consumed: Int
    let target: Int
    let remaining: Int

    private var progress: Double {
        guard target > 0 else { return 0 }
        return min(Double(consumed) / Double(target), 1.0)
    }

    private var ringColor: Color {
        switch progress {
        case 0..<0.5: return .green
        case 0.5..<0.85: return .yellow
        case 0.85..<1.0: return .orange
        default: return .red
        }
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(.quaternary, lineWidth: 14)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    ringColor.gradient,
                    style: StrokeStyle(lineWidth: 14, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.spring(duration: 0.8), value: progress)

            VStack(spacing: 4) {
                Text("\(remaining)")
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .contentTransition(.numericText())

                Text("remaining")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text("\(consumed) / \(target)")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(width: 180, height: 180)
    }
}

#Preview {
    CalorieRingView(consumed: 1450, target: 2100, remaining: 650)
        .padding()
}
