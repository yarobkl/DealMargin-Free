import SwiftUI
import SwiftData

struct NewDealView: View {
    let settings: AppSettings
    @Environment(\.modelContext) private var modelContext
    @State private var listPrice = ""
    @State private var costPrice = ""
    @State private var quantity = "1"
    @State private var discount = "0"
    @State private var commission = "5"
    @State private var minimumMargin = "20"
    @FocusState private var editing: Bool
    private struct Calculation: Identifiable {
        let id = UUID()
        let input: DealInput
        let result: DealResult
    }
    @State private var calculation: Calculation?

    init(settings: AppSettings) {
        self.settings = settings
        _commission = State(initialValue: NSDecimalNumber(decimal: settings.commissionRate * 100).stringValue)
        _minimumMargin = State(initialValue: NSDecimalNumber(decimal: settings.minimumMarginRate * 100).stringValue)
    }

    private var input: DealInput? {
        guard let list = Decimal(string: listPrice.replacingOccurrences(of: ",", with: "."), locale: Locale(identifier: "en_US_POSIX")),
              let cost = Decimal(string: costPrice.replacingOccurrences(of: ",", with: ".")),
              let qty = Int(quantity), let discountValue = Decimal(string: discount.replacingOccurrences(of: ",", with: "."), locale: Locale(identifier: "en_US_POSIX")),
              let commissionValue = Decimal(string: commission.replacingOccurrences(of: ",", with: "."), locale: Locale(identifier: "en_US_POSIX")), let marginValue = Decimal(string: minimumMargin.replacingOccurrences(of: ",", with: "."), locale: Locale(identifier: "en_US_POSIX")) else { return nil }
        guard list > 0, cost >= 0, qty > 0, qty <= 1000000000, (0...100).contains(discountValue), (0...100).contains(commissionValue), (0...100).contains(marginValue) else { return nil }
        return DealInput(currencyCode: settings.currencyCode, listPrice: list, costPrice: cost, quantity: qty, discountRate: discountValue / 100, commissionRate: commissionValue / 100, minimumMarginRate: marginValue / 100)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(tr("Deal inputs", settings.languageCode)) {
                    moneyField(tr("List price", settings.languageCode), text: $listPrice)
                    moneyField(tr("Cost price", settings.languageCode), text: $costPrice)
                    numberField(tr("Quantity", settings.languageCode), text: $quantity)
                    percentField(tr("Discount", settings.languageCode), text: $discount)
                    percentField(tr("Commission", settings.languageCode), text: $commission)
                    percentField(tr("Minimum margin", settings.languageCode), text: $minimumMargin)
                }
                Section {
                    Button(tr("Calculate deal", settings.languageCode)) {
                        guard let input else { return }
                        editing = false
                        calculation = Calculation(input: input, result: DealCalculator().calculate(input))
                    }
                    .disabled(input == nil)
                }
            }
            .navigationTitle(tr("New Deal", settings.languageCode))
            .toolbar { ToolbarItemGroup(placement: .keyboard) { Spacer(); Button(tr("Done", settings.languageCode)) { editing = false } } }
            .onChange(of: settings.commissionRate) { _, value in commission = NSDecimalNumber(decimal: value * 100).stringValue }
            .onChange(of: settings.minimumMarginRate) { _, value in minimumMargin = NSDecimalNumber(decimal: value * 100).stringValue }
            .sheet(item: $calculation) { item in
                DealResultView(input: item.input, result: item.result, onSave: { name, client in
                    modelContext.insert(Deal(input: item.input, result: item.result, name: name, clientName: client))
                }, languageCode: settings.languageCode, onSaveSimulation: { optimized, name, client in
                    modelContext.insert(Deal(input: optimized, result: DealCalculator().calculate(optimized),
                                             name: name, discountReferenceUnitPrice: item.input.listPrice, clientName: client))
                })
            }
        }
    }

    private func moneyField(_ title: String, text: Binding<String>) -> some View {
        LabeledContent(title + " (" + settings.currencyCode + ")") { TextField("0", text: text).keyboardType(.decimalPad).multilineTextAlignment(.trailing).focused($editing) }
    }
    private func numberField(_ title: String, text: Binding<String>) -> some View {
        LabeledContent(title) { TextField("0", text: text).keyboardType(.numberPad).multilineTextAlignment(.trailing).focused($editing) }
    }
    private func percentField(_ title: String, text: Binding<String>) -> some View {
        LabeledContent(title + " (%)") { TextField("0", text: text).keyboardType(.decimalPad).multilineTextAlignment(.trailing).focused($editing) }
    }
}
