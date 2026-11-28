import SwiftData
import SwiftUI

struct SavedDealsView: View {
    var languageCode: String = "en"
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Deal.createdAt, order: .reverse) private var deals: [Deal]

    var body: some View {
        NavigationStack {
            List {
                if deals.isEmpty {
                    ContentUnavailableView(tr("No saved deals", languageCode), systemImage: "tray", description: Text(tr("Your saved calculations will appear here.", languageCode)))
                } else {
                    ForEach(deals) { deal in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(deal.name.isEmpty ? tr("Untitled deal", languageCode) : deal.name).font(.headline)
                            Text("\(tr(deal.risk.rawValue, languageCode)) · \(deal.createdAt, format: .dateTime.month().day())")
                                .font(.caption).foregroundStyle(.secondary)
                            Text(tr("Profit", languageCode) + " " + deal.companyProfit.formatted(.currency(code: deal.currencyCode)))
                        }
                    }
                    .onDelete { indexSet in indexSet.map { deals[$0] }.forEach(modelContext.delete) }
                }
            }
            .navigationTitle(tr("Saved Deals", languageCode))
            .toolbar { EditButton().environment(\.locale, Locale(identifier: languageCode)) }
        }
    }
}
