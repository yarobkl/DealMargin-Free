import SwiftData
import SwiftUI

struct SavedDealsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Deal.createdAt, order: .reverse) private var deals: [Deal]

    var body: some View {
        NavigationStack {
            List {
                if deals.isEmpty {
                    ContentUnavailableView("No saved deals", systemImage: "tray", description: Text("Your saved calculations will appear here."))
                } else {
                    ForEach(deals) { deal in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(deal.name.isEmpty ? "Untitled deal" : deal.name).font(.headline)
                            Text("\(deal.risk.rawValue) · \(deal.createdAt, format: .dateTime.month().day())")
                                .font(.caption).foregroundStyle(.secondary)
                            Text("Profit \(deal.companyProfit, format: .number.precision(.fractionLength(2)))")
                        }
                    }
                    .onDelete { indexSet in indexSet.map { deals[$0] }.forEach(modelContext.delete) }
                }
            }
            .navigationTitle("Saved Deals")
            .toolbar { EditButton() }
        }
    }
}
