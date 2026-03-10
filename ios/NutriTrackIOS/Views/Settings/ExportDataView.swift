import SwiftUI

struct ExportDataView: View {
    @State private var exportRange: ExportRange = .lastWeek
    @State private var includeBreakdown = true
    @State private var isExporting = false
    @State private var showShareSheet = false
    @State private var exportedURL: URL?

    enum ExportRange: String, CaseIterable {
        case lastWeek = "Last 7 Days"
        case lastMonth = "Last 30 Days"
        case last3Months = "Last 3 Months"
        case allTime = "All Time"
    }

    var body: some View {
        List {
            Section {
                VStack(spacing: 12) {
                    Image(systemName: "square.and.arrow.up.circle.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(.green.gradient)

                    Text("Export Your Data")
                        .font(.headline)

                    Text("Download your nutrition logs as a CSV file that you can open in Excel, Google Sheets, or any spreadsheet app.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .listRowBackground(Color.clear)
            }

            Section("Date Range") {
                ForEach(ExportRange.allCases, id: \.self) { range in
                    Button {
                        exportRange = range
                    } label: {
                        HStack {
                            Text(range.rawValue)
                                .foregroundStyle(.primary)
                            Spacer()
                            if exportRange == range {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.green)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }

            Section {
                Toggle(isOn: $includeBreakdown) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Include Meal Breakdown")
                        Text("Separate columns for each meal slot")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .tint(.green)
            }

            Section {
                Button {
                    Task { await exportData() }
                } label: {
                    HStack {
                        Spacer()
                        if isExporting {
                            ProgressView().tint(.white)
                        } else {
                            Label("Export CSV", systemImage: "arrow.down.doc")
                                .fontWeight(.semibold)
                        }
                        Spacer()
                    }
                }
                .listRowBackground(Color.green)
                .foregroundStyle(.white)
                .disabled(isExporting)
            }
        }
        .navigationTitle("Export Data")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showShareSheet) {
            if let url = exportedURL {
                ShareSheet(items: [url])
            }
        }
    }

    private func exportData() async {
        isExporting = true

        let header = "Date,Meal,Food,Calories,Protein (g),Carbs (g),Fat (g)\n"
        let sampleRow = "2026-03-11,Breakfast,Whole Egg,155,13.0,1.1,11.0\n"
        let csvContent = header + sampleRow

        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("nutritrack_export.csv")
        try? csvContent.write(to: tempURL, atomically: true, encoding: .utf8)
        exportedURL = tempURL

        isExporting = false
        showShareSheet = true
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
