import SwiftUI
import Charts

struct TrendChartsView: View {
    let dailyData: [DailyTotals]

    var body: some View {
        VStack(spacing: 20) {
            calorieChart
            macroChart
        }
    }

    private var calorieChart: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Calories")
                .font(.headline)

            Chart(dailyData, id: \.date) { day in
                BarMark(
                    x: .value("Date", shortDate(day.date)),
                    y: .value("Calories", day.calories)
                )
                .foregroundStyle(.orange.gradient)
                .cornerRadius(4)
            }
            .frame(height: 180)
            .chartYAxis {
                AxisMarks(position: .leading) { value in
                    AxisValueLabel {
                        if let intVal = value.as(Int.self) {
                            Text("\(intVal)")
                                .font(.caption2)
                        }
                    }
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [4]))
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.background)
                .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
        )
    }

    private var macroChart: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Macros")
                .font(.headline)

            Chart {
                ForEach(dailyData, id: \.date) { day in
                    LineMark(
                        x: .value("Date", shortDate(day.date)),
                        y: .value("Grams", day.protein)
                    )
                    .foregroundStyle(by: .value("Macro", "Protein"))
                    .symbol(.circle)

                    LineMark(
                        x: .value("Date", shortDate(day.date)),
                        y: .value("Grams", day.carbs)
                    )
                    .foregroundStyle(by: .value("Macro", "Carbs"))
                    .symbol(.square)

                    LineMark(
                        x: .value("Date", shortDate(day.date)),
                        y: .value("Grams", day.fat)
                    )
                    .foregroundStyle(by: .value("Macro", "Fat"))
                    .symbol(.triangle)
                }
            }
            .chartForegroundStyleScale([
                "Protein": .blue,
                "Carbs": .orange,
                "Fat": .purple
            ])
            .frame(height: 200)
            .chartYAxis {
                AxisMarks(position: .leading) { value in
                    AxisValueLabel {
                        if let val = value.as(Double.self) {
                            Text("\(Int(val))g")
                                .font(.caption2)
                        }
                    }
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [4]))
                }
            }
            .chartLegend(position: .bottom)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.background)
                .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
        )
    }

    private func shortDate(_ dateString: String) -> String {
        let parts = dateString.split(separator: "-")
        guard parts.count == 3 else { return dateString }
        return "\(parts[1])/\(parts[2])"
    }
}

#Preview {
    TrendChartsView(dailyData: [
        DailyTotals(date: "2026-03-01", calories: 1800, protein: 140, carbs: 180, fat: 60, mealBreakdown: nil),
        DailyTotals(date: "2026-03-02", calories: 2100, protein: 160, carbs: 200, fat: 70, mealBreakdown: nil),
        DailyTotals(date: "2026-03-03", calories: 1950, protein: 150, carbs: 190, fat: 65, mealBreakdown: nil),
    ])
    .padding()
}
