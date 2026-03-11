import SwiftUI

struct MacroCoachView: View {
    let session: CoachSession?
    @State private var isExpanded = true

    var body: some View {
        if let session {
            VStack(spacing: 16) {
                header(session)

                if isExpanded {
                    expandedContent(session)
                }
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(.background)
                    .shadow(color: .black.opacity(0.06), radius: 12, y: 4)
            )
        }
    }

    private func header(_ session: CoachSession) -> some View {
        Button {
            withAnimation(.spring(duration: 0.3)) {
                isExpanded.toggle()
            }
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(.green.opacity(0.15))
                        .frame(width: 44, height: 44)

                    Image(systemName: "brain.head.profile")
                        .font(.title3)
                        .foregroundStyle(.green)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Daily Debrief")
                        .font(.headline)
                        .foregroundStyle(.primary)

                    Text("Score: \(session.overallScore)/100")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                scoreRing(session.overallScore)

                Image(systemName: "chevron.down")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .rotationEffect(.degrees(isExpanded ? 0 : -90))
            }
        }
        .buttonStyle(.plain)
    }

    private func expandedContent(_ session: CoachSession) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(session.summary)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if !session.highlights.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Highlights", systemImage: "star.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.yellow)

                    ForEach(session.highlights, id: \.self) { highlight in
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.caption)
                                .foregroundStyle(.green)
                                .padding(.top, 2)

                            Text(highlight)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            if !session.suggestions.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Suggestions", systemImage: "lightbulb.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.orange)

                    ForEach(session.suggestions, id: \.self) { suggestion in
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "arrow.right.circle")
                                .font(.caption)
                                .foregroundStyle(.blue)
                                .padding(.top, 2)

                            Text(suggestion)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    private func scoreRing(_ score: Int) -> some View {
        let progress = Double(score) / 100.0
        let color: Color = score >= 80 ? .green : score >= 60 ? .yellow : .orange

        return ZStack {
            Circle()
                .stroke(.quaternary, lineWidth: 3)
                .frame(width: 36, height: 36)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(color, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .frame(width: 36, height: 36)
                .rotationEffect(.degrees(-90))

            Text("\(score)")
                .font(.caption2.weight(.bold).monospacedDigit())
        }
    }
}

#Preview {
    MacroCoachView(session: CoachSession(
        id: "1",
        date: "2026-03-10",
        summary: "Good day overall! You hit your protein target and stayed within your calorie budget.",
        highlights: ["Hit protein target", "Good fiber intake"],
        suggestions: ["Try to spread meals more evenly", "Consider adding more vegetables"],
        overallScore: 82
    ))
    .padding()
}
