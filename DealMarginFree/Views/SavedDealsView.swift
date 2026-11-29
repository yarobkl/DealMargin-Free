import SwiftData
import SwiftUI

struct SavedDealsView: View {
    let settings: AppSettings
    private var languageCode: String { settings.displayLanguageCode }
    @Environment(\.modelContext) private var modelContext
    @State private var selectedOffer: Deal?
    @State private var editedOffer: Deal?
    @Query(sort: \Deal.createdAt, order: .reverse) private var deals: [Deal]

    var body: some View {
        NavigationStack {
            List {
                if deals.isEmpty {
                    ContentUnavailableView(tr("No saved deals", languageCode), systemImage: "tray", description: Text(tr("Your saved calculations will appear here.", languageCode)))
                } else {
                    ForEach(deals) { deal in
                        VStack(alignment: .leading, spacing: 8) {
                            Button {
                                editedOffer = deal
                            } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(deal.name.isEmpty ? deal.clientName ?? tr("Untitled deal", languageCode) : deal.name)
                                        .font(.headline)
                                    if !deal.name.isEmpty, let clientName = deal.clientName {
                                        Text(clientName)
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                    }
                                    Text("\(tr(deal.risk.rawValue, languageCode)) · \(deal.createdAt, format: .dateTime.month().day())")
                                        .font(.caption).foregroundStyle(.secondary)
                                    Text(tr("Profit", languageCode) + " " + deal.companyProfit.formatted(.currency(code: deal.currencyCode)))
                                }
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.borderless)
                            .foregroundStyle(Color.primary)
                            .accessibilityIdentifier("editSavedOffer")
                            Button {
                                selectedOffer = deal
                            } label: {
                                Label(tr("Resume offer", languageCode), systemImage: "arrow.uturn.forward")
                            }
                            .buttonStyle(.borderless)
                            .accessibilityIdentifier("resumeSavedOffer")
                        }
                        .listRowBackground(AppTheme.surface)
                    }
                    .onDelete { indexSet in indexSet.map { deals[$0] }.forEach(modelContext.delete) }
                }
            }
            .dealMarginListPalette()
            .tint(AppTheme.accent)
            .navigationTitle(tr("Saved Deals", languageCode))
            .toolbar { EditButton().environment(\.locale, Locale(identifier: languageCode)) }
            .sheet(item: $editedOffer) { offer in
                NewDealView(settings: settings, savedOffer: offer)
            }
            .sheet(item: $selectedOffer) { offer in
                let input = offer.savedInput
                let calculator = DealCalculator()
                let result = calculator.calculate(input)
                let reference = offer.discountReferenceUnitPrice ?? input.listPrice
                DealResultView(input: input, result: result, onSave: { name, client in
                    modelContext.insert(Deal(input: input, result: result, name: name,
                                             discountReferenceUnitPrice: reference, clientName: client))
                }, languageCode: languageCode, onSaveSimulation: { simulated, name, client in
                    modelContext.insert(Deal(input: simulated, result: calculator.calculate(simulated),
                                             name: name, discountReferenceUnitPrice: reference, clientName: client))
                }, savedName: offer.name, savedClientName: offer.clientName, discountReferenceUnitPrice: reference)
            }
        }
    }
}
