import SwiftUI

struct FoodSearchView: View {
    let mealSlot: MealSlotType
    let date: Date
    let onDismiss: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var vm = FoodSearchViewModel()
    @State private var showBarcodeScanner = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                searchBar
                content
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Add Food")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showBarcodeScanner = true
                    } label: {
                        Image(systemName: "barcode.viewfinder")
                    }
                }
            }
            .sheet(isPresented: $showBarcodeScanner) {
                BarcodeScannerView { barcode in
                    showBarcodeScanner = false
                    Task { await vm.lookupBarcode(barcode) }
                }
            }
            .navigationDestination(item: $vm.selectedFood) { food in
                ServingSizeView(
                    food: food,
                    mealSlot: mealSlot,
                    date: date
                ) {
                    onDismiss()
                    dismiss()
                }
            }
            .task {
                vm.selectedMealSlot = mealSlot
                vm.selectedDate = date
                await vm.loadRecentFoods()
            }
        }
    }

    private var searchBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)

                TextField("Search foods...", text: $vm.searchQuery)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .submitLabel(.search)
                    .onChange(of: vm.searchQuery) { _, _ in
                        vm.search()
                    }

                if !vm.searchQuery.isEmpty {
                    Button {
                        vm.clearSearch()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(12)
            .background(.ultraThinMaterial, in: .rect(cornerRadius: 12))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    @ViewBuilder
    private var content: some View {
        if vm.isSearching {
            ProgressView("Searching...")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if !vm.searchQuery.isEmpty {
            searchResultsList
        } else {
            recentsList
        }
    }

    private var searchResultsList: some View {
        List {
            if vm.searchResults.isEmpty && !vm.searchQuery.isEmpty {
                ContentUnavailableView(
                    "No Results",
                    systemImage: "magnifyingglass",
                    description: Text("Try a different search term")
                )
            } else {
                ForEach(vm.searchResults) { food in
                    FoodRow(food: food) {
                        vm.selectFood(food)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private var recentsList: some View {
        List {
            if !vm.recentFoods.isEmpty {
                Section("Recent") {
                    ForEach(vm.recentFoods) { food in
                        FoodRow(food: food) {
                            vm.selectFood(food)
                        }
                    }
                }
            } else {
                ContentUnavailableView(
                    "Search for Food",
                    systemImage: "fork.knife",
                    description: Text("Search by name or scan a barcode")
                )
            }
        }
        .listStyle(.insetGrouped)
    }
}

private struct FoodRow: View {
    let food: Food
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(food.name)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)

                    if let brand = food.brand, !brand.isEmpty {
                        Text(brand)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(Int(food.caloriesPer100g))")
                        .font(.subheadline.weight(.semibold).monospacedDigit())

                    Text("kcal/100g")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    FoodSearchView(mealSlot: .breakfast, date: .now) {}
}
