import SwiftUI

struct DietaryPreferencesView: View {
    @Bindable var vm: OnboardingViewModel

    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Text("Dietary Preferences")
                        .font(.title.bold())

                    Text("Select any that apply to your diet")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 24)

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(DietaryPreference.allCases) { pref in
                        PreferenceChip(
                            preference: pref,
                            isSelected: vm.dietaryPreferences.contains(pref)
                        ) {
                            withAnimation(.spring(duration: 0.2)) {
                                vm.togglePreference(pref)
                            }
                        }
                    }
                }
                .padding(.horizontal, 24)

                if !vm.dietaryPreferences.isEmpty && !vm.dietaryPreferences.contains(.none) {
                    VStack(spacing: 8) {
                        Text("Selected")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)

                        FlowLayout(spacing: 8) {
                            ForEach(Array(vm.dietaryPreferences), id: \.self) { pref in
                                HStack(spacing: 4) {
                                    Image(systemName: pref.icon)
                                        .font(.caption)
                                    Text(pref.displayName)
                                        .font(.caption.weight(.medium))
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(.green.opacity(0.15), in: .capsule)
                                .foregroundStyle(.green)
                            }
                        }
                    }
                    .padding(.horizontal, 24)
                }
            }
        }
    }
}

private struct PreferenceChip: View {
    let preference: DietaryPreference
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: preference.icon)
                    .font(.title2)
                    .foregroundStyle(isSelected ? .green : .secondary)

                Text(preference.displayName)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.green.opacity(0.08) : Color(.tertiarySystemFill))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? .green : .clear, lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrange(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(proposal: proposal, subviews: subviews)
        for (index, frame) in result.frames.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY), proposal: .init(frame.size))
        }
    }

    private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, frames: [CGRect]) {
        let maxWidth = proposal.width ?? .infinity
        var frames: [CGRect] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth && x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            frames.append(CGRect(origin: CGPoint(x: x, y: y), size: size))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
        }

        return (CGSize(width: maxWidth, height: y + rowHeight), frames)
    }
}

#Preview {
    DietaryPreferencesView(vm: OnboardingViewModel())
}
