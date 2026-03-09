import SwiftUI

struct RestDurationPicker: View {
    @Binding var totalSeconds: Int

    var body: some View {
        HStack(spacing: 0) {
            Picker("Minutes", selection: Binding(
                get: { totalSeconds / 60 },
                set: { totalSeconds = $0 * 60 + (totalSeconds % 60) }
            )) {
                ForEach(0..<6, id: \.self) { m in
                    Text(m == 0 ? "0 min" : "\(m) min")
                        .tag(m)
                }
            }
            .pickerStyle(.wheel)
            .frame(maxWidth: .infinity)

            Picker("Seconds", selection: Binding(
                get: { totalSeconds % 60 },
                set: { totalSeconds = (totalSeconds / 60) * 60 + $0 }
            )) {
                ForEach(Array(stride(from: 0, through: 55, by: 5)), id: \.self) { s in
                    Text("\(s)s")
                        .tag(s)
                }
            }
            .pickerStyle(.wheel)
            .frame(maxWidth: .infinity)
        }
        .frame(height: 120)
    }
}

#Preview {
    RestDurationPicker(totalSeconds: .constant(90))
        .padding()
}
