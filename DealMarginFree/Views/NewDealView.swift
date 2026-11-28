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
    @State private var showingResult = false
    @State private var result: DealResult?

    init(settings: AppSettings) {
        self.settings = settings
        _commission = State(initialValue: NSDecimalNumber(decimal: settings.commissionRate * 100).stringValue)
        _minimumMargin = State(initialValue: NSDecimalNumber(decimal: settings.minimumMarginRate * 100).stringValue)
    }

    private var input: DealInput? {
        guard let list = Decimal(string: listPrice.replacingOccurrences(of: ",", with: ".")),
              let cost = Decimal(string: costPrice.replacingOccurrences(of: ",", with: ".")),
              let qty = Int(quantity), let discountValue = Decimal(string: discount),
              let commissionValue = Decimal(string: commission), let marginValue = Decimal(string: minimumMargin) else { return nil }
        return DealInput(currencyCode: settings.currencyCode, listPrice: list, costPrice: cost, quantity: qty, discountRate: discountValue / 100, commissionRate: commissionValue / 100, minimumMarginRate: marginValue / 100)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Deal inputs") {
                    moneyField("List price", text: $listPrice)
                    moneyField("Cost price", text: $costPrice)
                    numberField("Quantity", text: $quantity)
                    percentField("Discount", text: $discount)
                    percentField("Commission", text: $commission)
                    percentField("Minimum margin", text: $minimumMargin)
                }
                Section {
                    Button("Calculate deal") {
                        guard let input else { return }
                        result = DealCalculator().calculate(input)
                        showingResult = true
                    }
                    .disabled(input == nil)
                }
            }
            .navigationTitle("New Deal")
            .sheet(isPresented: $showingResult) {
                if let result, let input {
                    DealResultView(input: input, result: result) { name in
                        modelContext.insert(Deal(input: input, result: result, name: name))
                    }
                }
            }
        }
    }

    private func moneyField(_ title: String, text: Binding<String>) -> some View {
        TextField(title, text: text).keyboardType(.decimalPad)
    }
    private func numberField(_ title: String, text: Binding<String>) -> some View {
        TextField(title, text: text).keyboardType(.numberPad)
    }
    private func percentField(_ title: String, text: Binding<String>) -> some View {
        TextField(title + " (%)", text: text).keyboardType(.decimalPad)
    }
}
