import SwiftUI

struct UnitsView: View {
    @AppStorage("weightUnit") private var weightUnit = "kg"
    @AppStorage("heightUnit") private var heightUnit = "cm"
    @AppStorage("energyUnit") private var energyUnit = "kcal"

    var body: some View {
        List {
            Section("Weight") {
                Picker("Weight Unit", selection: $weightUnit) {
                    Text("Kilograms (kg)").tag("kg")
                    Text("Pounds (lbs)").tag("lbs")
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }

            Section("Height") {
                Picker("Height Unit", selection: $heightUnit) {
                    Text("Centimeters (cm)").tag("cm")
                    Text("Feet & Inches (ft/in)").tag("ft")
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }

            Section("Energy") {
                Picker("Energy Unit", selection: $energyUnit) {
                    Text("Kilocalories (kcal)").tag("kcal")
                    Text("Kilojoules (kJ)").tag("kJ")
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }
        }
        .navigationTitle("Units & Measurements")
        .navigationBarTitleDisplayMode(.inline)
    }
}
