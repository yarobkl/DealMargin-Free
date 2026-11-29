import SwiftUI
import SwiftData

struct NewDealView: View {
    let settings: AppSettings
    var savedOffer: Deal? = nil
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var listPrice = ""
    @State private var costPrice = ""
    @State private var quantity = "1"
    @State private var discount: Decimal = 0
    @State private var commission: Decimal = 5
    @State private var minimumMargin: Decimal = 20
    private enum Field: Hashable {
        case list, cost, quantity

        var next: Field? {
            switch self {
            case .list: .cost
            case .cost: .quantity
            case .quantity: nil
            }
        }

        var accessibilityID: String {
            switch self {
            case .list: "offerListPrice"
            case .cost: "offerCostPrice"
            case .quantity: "offerQuantity"
            }
        }
    }
    @FocusState private var editing: Field?
    private struct Calculation: Identifiable {
        let id = UUID()
        let input: DealInput
        let result: DealResult
    }
    @State private var calculation: Calculation?
    @State private var capturedDemo = false

    init(settings: AppSettings, savedOffer: Deal? = nil) {
        self.settings = settings
        self.savedOffer = savedOffer
        let saved = savedOffer?.savedInput
        let separator = Locale(identifier: settings.displayLanguageCode).decimalSeparator ?? "."
        _listPrice = State(initialValue: saved.map {
            NSDecimalNumber(decimal: $0.listPrice).stringValue.replacingOccurrences(of: ".", with: separator)
        } ?? "")
        _costPrice = State(initialValue: saved.map {
            NSDecimalNumber(decimal: $0.costPrice).stringValue.replacingOccurrences(of: ".", with: separator)
        } ?? "")
        _quantity = State(initialValue: saved.map { String($0.quantity) } ?? "1")
        _discount = State(initialValue: (saved?.discountRate ?? 0) * 100)
        _commission = State(initialValue: (saved?.commissionRate ?? settings.commissionRate) * 100)
        _minimumMargin = State(initialValue: (saved?.minimumMarginRate ?? settings.minimumMarginRate) * 100)
    }

    private var currencyCode: String { savedOffer?.currencyCode ?? settings.currencyCode }
    private var input: DealInput? {
        guard let list = DealCalculator.parseEnteredPrice(listPrice), let cost = DealCalculator.parseEnteredPrice(costPrice),
              let qty = Int(quantity), list > 0, qty > 0, qty <= 1000000000 else { return nil }
        return DealInput(currencyCode: currencyCode, listPrice: list, costPrice: cost, quantity: qty,
                         discountRate: discount / 100, commissionRate: commission / 100, minimumMarginRate: minimumMargin / 100)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(tr("Deal inputs", settings.displayLanguageCode)) {
                    numberField(tr("List price", settings.displayLanguageCode) + " (" + currencyCode + ")", text: $listPrice, field: .list)
                    numberField(tr("Cost price", settings.displayLanguageCode) + " (" + currencyCode + ")", text: $costPrice, field: .cost)
                    numberField(tr("Quantity", settings.displayLanguageCode), text: $quantity, field: .quantity)
                    PercentageWheelRow(title: tr("Discount", settings.displayLanguageCode), selection: $discount, languageCode: settings.displayLanguageCode)
                    PercentageWheelRow(title: tr("Commission", settings.displayLanguageCode), selection: $commission, languageCode: settings.displayLanguageCode)
                    PercentageWheelRow(title: tr("Minimum margin", settings.displayLanguageCode), selection: $minimumMargin, languageCode: settings.displayLanguageCode)
                }.listRowBackground(AppTheme.surface)
                Section {
                    Button(tr("Calculate deal", settings.displayLanguageCode)) {
                        guard let input else { return }
                        editing = nil
                        calculation = Calculation(input: input, result: DealCalculator().calculate(input))
                    }
                    .disabled(input == nil)
                }.listRowBackground(AppTheme.surface)
            }
            .dealMarginListPalette()
            .tint(AppTheme.accent)
            .navigationTitle(tr(savedOffer == nil ? "New Deal" : "Edit offer", settings.displayLanguageCode))
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button(tr(editing?.next == nil ? "Done" : "Next", settings.displayLanguageCode)) {
                        advanceFocus()
                    }
                    .accessibilityIdentifier("offerKeyboardAdvance")
                }
                if savedOffer != nil {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(tr("Close", settings.displayLanguageCode)) { dismiss() }
                    }
                }
            }
            .onChange(of: settings.commissionRate) { _, value in
                if savedOffer == nil { commission = value * 100 }
            }
            .onChange(of: settings.minimumMarginRate) { _, value in
                if savedOffer == nil { minimumMargin = value * 100 }
            }
            #if DEBUG
            .task {
                guard let page = StoreCapture.screen, page == "new" || StoreCapture.resultScreens.contains(page), !capturedDemo else { return }
                capturedDemo = true
                let demo = StoreCapture.quote
                if page == "video" {
                    try? await Task.sleep(for: .seconds(2))
                    listPrice = "10000"
                    try? await Task.sleep(for: .seconds(1))
                    costPrice = "6000"
                    try? await Task.sleep(for: .seconds(1))
                    discount = 5
                    try? await Task.sleep(for: .seconds(2))
                } else {
                    listPrice = "10000"
                    costPrice = "6000"
                    discount = 5
                    try? await Task.sleep(for: .milliseconds(300))
                }
                if page != "new" {
                    calculation = Calculation(input: demo, result: DealCalculator().calculate(demo))
                }
            }
            #endif
            .sheet(item: $calculation) { item in
                let reference = savedOffer.flatMap {
                    $0.listPrice == item.input.listPrice ? $0.discountReferenceUnitPrice : nil
                } ?? item.input.listPrice
                DealResultView(input: item.input, result: item.result, onSave: { name, client in
                    if let savedOffer {
                        savedOffer.apply(input: item.input, result: item.result, name: name, clientName: client,
                                         discountReferenceUnitPrice: reference == item.input.listPrice ? nil : reference)
                    } else {
                        modelContext.insert(Deal(input: item.input, result: item.result, name: name, clientName: client))
                    }
                }, languageCode: settings.displayLanguageCode, onSaveSimulation: { optimized, name, client in
                    modelContext.insert(Deal(input: optimized, result: DealCalculator().calculate(optimized),
                                             name: name, discountReferenceUnitPrice: reference, clientName: client))
                }, savedName: savedOffer?.name ?? "", savedClientName: savedOffer?.clientName,
                   discountReferenceUnitPrice: savedOffer == nil ? nil : reference, isEditingSavedOffer: savedOffer != nil)
            }
        }
    }

    private func advanceFocus() {
        editing = editing?.next
    }

    private func numberField(_ title: String, text: Binding<String>, field: Field) -> some View {
        HStack(spacing: 12) {
            Text(title).onTapGesture { editing = field }.accessibilityHidden(true)
            TextField(title, text: text, prompt: Text("0"))
                .keyboardType(field == .quantity ? .numberPad : .decimalPad)
                .multilineTextAlignment(.trailing)
                .focused($editing, equals: field)
                .submitLabel(field.next == nil ? .done : .next)
                .onSubmit { editing = field.next }
                .frame(maxWidth: .infinity, minHeight: 44)
                .accessibilityLabel(title)
                .accessibilityIdentifier(field.accessibilityID)
        }
    }
}

/// A picker with independent integer and hundredth wheels; any value from 0 to 100% remains selectable.
struct PercentageWheelRow: View {
    let title: String
    @Binding var selection: Decimal
    let languageCode: String
    @State private var presented = false
    @State private var whole = 0
    @State private var cents = 0

    private var locale: Locale { Locale(identifier: languageCode) }
    private var value: String {
        (selection / 100).formatted(.percent.precision(.fractionLength(0...2)).locale(locale))
    }

    var body: some View {
        Button {
            let scaled = Int((NSDecimalNumber(decimal: min(100, max(0, selection))).doubleValue * 100).rounded())
            whole = scaled / 100
            cents = scaled % 100
            presented = true
        } label: {
            HStack {
                Text(title).foregroundStyle(Color.primary)
                Spacer()
                Text(value).monospacedDigit().foregroundStyle(Color.primary)
                Image(systemName: "chevron.up.chevron.down").font(.caption).foregroundStyle(.secondary)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityValue(value)
        .sheet(isPresented: $presented) {
            NavigationStack {
                HStack(spacing: 4) {
                    Picker(title, selection: $whole) {
                        ForEach(0...100, id: \.self) { Text(String($0)).tag($0) }
                    }
                    .pickerStyle(.wheel)
                    .accessibilityLabel(tr("Whole percent", languageCode))
                    Text(locale.decimalSeparator ?? ".").accessibilityHidden(true)
                    Picker(title, selection: $cents) {
                        ForEach(0..<100, id: \.self) { Text(String(format: "%02d", $0)).tag($0) }
                    }
                    .pickerStyle(.wheel)
                    .disabled(whole == 100)
                    .accessibilityLabel(tr("Hundredths of a percent", languageCode))
                    Text("%").accessibilityHidden(true)
                }
                .padding()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(AppTheme.background)
                .dealMarginNavigationPalette()
                .onChange(of: whole) { _, next in if next == 100 { cents = 0 } }
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(tr("Cancel", languageCode)) { presented = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(tr("Done", languageCode)) {
                            selection = Decimal(whole) + Decimal(whole == 100 ? 0 : cents) / 100
                            presented = false
                        }
                    }
                }
            }
            .presentationDetents([.medium, .large])
        }
    }
}
