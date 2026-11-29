import SwiftUI
import Charts
#if canImport(FoundationModels)
import FoundationModels
#endif

struct DealResultView: View {
    let input: DealInput
    let result: DealResult
    let onSave: (String, String?) -> Void
    var languageCode: String = "en"
    var onSaveSimulation: ((DealInput, String, String?) -> Void)? = nil
    var savedName: String = ""
    var savedClientName: String? = nil
    var discountReferenceUnitPrice: Decimal? = nil
    var isEditingSavedOffer = false
    private enum AmountField: Hashable { case price, cost }
    @FocusState private var focusedAmount: AmountField?
    @State private var priceEntry: String?
    @State private var costEntry: String?
    @Environment(\.dismiss) private var dismiss
    @State private var dealName = ""
    @State private var clientName = ""
    private enum OfferDetailField: Hashable { case client, title }
    @FocusState private var focusedOfferDetail: OfferDetailField?
    @State private var price: Double = 0
    @State private var cost: Double = 0
    @State private var commission: Double = 0
    @State private var target: Double = 0

    private func l(_ en: String, _ fr: String, _ es: String) -> String {
        languageCode == "fr" ? fr : languageCode == "es" ? es : en
    }
    private func d(_ value: Decimal) -> Double { NSDecimalNumber(decimal: value).doubleValue }
    private var referenceUnitPrice: Decimal { discountReferenceUnitPrice ?? input.listPrice }
    private let discountPresets = [5, 10, 15]
    private var totalListPrice: Double { d(referenceUnitPrice) * Double(input.quantity) }
    private var discountPercent: Binding<Decimal> {
        Binding(get: {
            guard totalListPrice > 0 else { return 0 }
            return Decimal(min(100, max(0, (1 - price / totalListPrice) * 100)))
        }, set: {
            focusedAmount = nil
            priceEntry = nil
            price = d(referenceUnitPrice * Decimal(input.quantity) * (1 - $0 / 100))
        })
    }
    private var originalCost: Double { d(input.costPrice) * Double(input.quantity) }
    private var profit: Double { price * (1 - commission / 100) - cost }
    private var margin: Double { price > 0 ? profit / price * 100 : 0 }
    private var floorPrice: Double? {
        let factor = 1 - (commission + target) / 100
        return factor > 0 ? (cost / factor * 100).rounded(.up) / 100 : nil
    }
    private var simulatedInput: DealInput? {
        guard input.quantity > 0, price > 0, price.isFinite, cost.isFinite,
              cost >= 0, (0...100).contains(commission), (0...100).contains(target) else { return nil }
        let quantity = Decimal(input.quantity)
        return DealInput(currencyCode: input.currencyCode, listPrice: Decimal(price) / quantity,
                         costPrice: Decimal(cost) / quantity, quantity: input.quantity, discountRate: 0,
                         commissionRate: Decimal(commission) / 100, minimumMarginRate: Decimal(target) / 100)
    }
    private var statusColor: Color { profit < 0 || price <= 0 ? AppTheme.risky : margin < target ? AppTheme.review : AppTheme.safe }
    private func money(_ value: Double, showDecimals: Bool = true) -> String {
        let locale = Locale(identifier: languageCode)
        if showDecimals { return value.formatted(.currency(code: input.currencyCode).locale(locale)) }
        return value.formatted(.currency(code: input.currencyCode).precision(.fractionLength(0)).locale(locale))
    }
    private func percent(_ value: Double) -> String {
        (value / 100).formatted(.percent.precision(.fractionLength(1)).locale(Locale(identifier: languageCode)))
    }
    private func reset() {
        priceEntry = nil
        costEntry = nil
        price = d(result.netPrice)
        cost = originalCost
        commission = d(input.commissionRate) * 100
        target = d(input.minimumMarginRate) * 100
    }
    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    panel {
                        Label(l("Original offer", "Offre initiale", "Oferta inicial"), systemImage: "chart.line.uptrend.xyaxis")
                            .font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                        Text(money(d(result.companyProfit))).font(.system(.largeTitle, design: .rounded).weight(.bold))
                            .foregroundStyle(result.companyProfit < 0 ? AppTheme.risky : Color.primary)
                        Text(tr(result.risk.rawValue, languageCode)).font(.caption.weight(.bold))
                            .foregroundStyle(result.risk == .risky ? AppTheme.risky : result.risk == .review ? AppTheme.review : AppTheme.safe)
                        Divider()
                        metric(tr("Net price", languageCode), money(d(result.netPrice)))
                        metric(tr("Gross margin", languageCode), money(d(result.grossMargin)))
                        metric(tr("Commission", languageCode), money(d(result.commissionAmount)))
                        metric(tr("Maximum safe discount", languageCode), percent(d(result.maxSafeDiscountRate) * 100))
                    }
                    panel {
                        Label(l("Deal Intelligence", "Deal Intelligence", "Deal Intelligence"), systemImage: "sparkles").font(.title2.bold())
                        Text(result.companyProfit < 0
                             ? l("This offer loses money after commission. Negotiate price, cost or commission before accepting.", "Cette offre est déficitaire après commission. Négociez le prix, le coût ou la commission avant de l’accepter.", "Esta oferta pierde dinero tras la comisión. Negocia el precio, coste o comisión antes de aceptarla.")
                             : l("Compare your profit after commission with your margin target before accepting.", "Comparez votre bénéfice après commission à votre objectif de marge avant d’accepter.", "Compara el beneficio tras comisión con tu objetivo de margen antes de aceptar."))
                            .foregroundStyle(.secondary)
                        Text(l("Calculated scenarios • not acceptance probabilities", "Scénarios calculés • pas de probabilités d’acceptation", "Escenarios calculados • no probabilidades de aceptación")).font(.caption).foregroundStyle(.secondary)
                        scenarios
                        negotiationLevels
                    }.id("intelligence")
                    panel {
                        Label(l("Smart simulator", "Simulateur intelligent", "Simulador inteligente"), systemImage: "slider.horizontal.3").font(.title2.bold())
                        discountShortcuts
                        PercentageWheelRow(title: tr("Discount", languageCode), selection: discountPercent, languageCode: languageCode)
                            .disabled(totalListPrice <= 0)
                        amountField(l("Net selling price", "Prix net de vente", "Precio neto"), value: $price, field: .price)
                        sellingPriceAdjustments
                        amountField(l("Total cost", "Coût total", "Coste total"), value: $cost, field: .cost)
                        PercentageWheelRow(title: tr("Commission", languageCode), selection: decimalBinding($commission), languageCode: languageCode)
                        PercentageWheelRow(title: l("Net margin target", "Objectif de marge nette", "Objetivo de margen neto"),
                                           selection: decimalBinding($target), languageCode: languageCode)
                        Divider()
                        metric(l("Simulated profit", "Bénéfice simulé", "Beneficio simulado"), money(profit))
                        Text(percent(margin)).font(.largeTitle.bold()).foregroundStyle(statusColor)
                        Text(price <= 0 || profit < 0 ? l("Loss-making", "Déficitaire", "Deficitaria") : margin < target ? l("Below target", "Sous objectif", "Bajo objetivo") : l("Target reached", "Objectif atteint", "Objetivo alcanzado")).foregroundStyle(statusColor)
                        Chart {
                            BarMark(x: .value("Profit", d(result.companyProfit)), y: .value("Offer", l("Original", "Initiale", "Inicial"))).foregroundStyle(Color.secondary)
                            BarMark(x: .value("Profit", profit), y: .value("Offer", l("Simulation", "Simulation", "Simulación"))).foregroundStyle(statusColor)
                            RuleMark(x: .value("Zero", 0)).foregroundStyle(Color.secondary)
                        }.frame(height: 110).id("comparison").accessibilityLabel(l("Profit comparison", "Comparaison des bénéfices", "Comparación de beneficios"))
                        if let floorPrice {
                            metric(l("Minimum net price for target", "Prix net minimum pour l’objectif", "Precio neto mínimo para el objetivo"), money(floorPrice))
                        } else {
                            Text(l("Target cannot be reached with these rates.", "Objectif impossible avec ces taux.", "Objetivo imposible con estas tasas.")).foregroundStyle(AppTheme.review)
                        }
                        metric(l("Change in profit", "Écart de bénéfice", "Cambio de beneficio"), money(profit - d(result.companyProfit)))
                        Button(l("Reset simulation", "Réinitialiser la simulation", "Restablecer simulación")) { reset() }.buttonStyle(.bordered)
                    }.id("simulator")
                    panel {
                        DealCoachView(snapshot: CoachSnapshot(
                            language: languageCode, currency: input.currencyCode,
                            originalProfit: d(result.companyProfit), price: price, cost: cost,
                            commission: commission, target: target, profit: profit, margin: margin,
                            floor: floorPrice, quantity: input.quantity))
                    }.id("coach")
                    panel {
                        Label(l("Offer details", "Détails de l’offre", "Datos de la oferta"),
                              systemImage: "doc.text").font(.title3.bold())
                        offerDetailField(label: tr("Client or company (optional)", languageCode),
                                         example: l("e.g. Horizon Studio", "Ex. : Atelier Horizon", "Ej.: Estudio Horizonte"),
                                         text: $clientName, field: .client)
                        offerDetailField(label: tr("Offer title (optional)", languageCode),
                                         example: l("e.g. Showroom equipment", "Ex. : Équipement du showroom", "Ej.: Equipamiento de exposición"),
                                         text: $dealName, field: .title)
                        Button { onSave(dealName, clientName); dismiss() } label: {
                            Label(isEditingSavedOffer ? tr("Save changes", languageCode) : discountReferenceUnitPrice == nil
                                  ? l("Save original offer", "Enregistrer l’offre initiale", "Guardar oferta inicial")
                                  : l("Save a copy", "Enregistrer une copie", "Guardar una copia"),
                                  systemImage: "tray.and.arrow.down").frame(maxWidth: .infinity)
                        }.buttonStyle(.borderedProminent).tint(AppTheme.actionFill).foregroundStyle(.white).controlSize(.large)
                        if let onSaveSimulation, let optimized = simulatedInput {
                            Button {
                                onSaveSimulation(optimized, dealName, clientName)
                                dismiss()
                            } label: {
                                Label(l("Save simulated offer", "Enregistrer la simulation", "Guardar simulación"), systemImage: "square.and.arrow.down").frame(maxWidth: .infinity)
                            }.buttonStyle(.bordered).controlSize(.large)
                        }
                    }.id("save")
                }.padding()
            }
            .background(AppTheme.background)
            .dealMarginNavigationPalette()
            .tint(AppTheme.accent)
            .navigationTitle(tr("Deal Result", languageCode))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(tr("Close", languageCode)) { dismiss() } }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button(tr("Done", languageCode)) {
                        focusedAmount = nil
                        focusedOfferDetail = nil
                    }
                }
            }
            .onChange(of: focusedAmount) { previous, next in
                if previous != next {
                    if previous == .price { priceEntry = nil }
                    if previous == .cost { costEntry = nil }
                }
            }
            .onAppear {
                dealName = savedName
                clientName = savedClientName ?? ""
                reset()
            }
            #if DEBUG
            .task {
                guard let page = StoreCapture.screen, ["intelligence", "simulator", "comparison", "coach", "video", "coach-format", "save"].contains(page) else { return }
                if page == "video" {
                    try? await Task.sleep(for: .seconds(3))
                    withAnimation(.easeInOut(duration: 0.65)) { proxy.scrollTo("intelligence", anchor: .top) }
                    try? await Task.sleep(for: .seconds(3))
                    withAnimation(.easeInOut(duration: 0.65)) { proxy.scrollTo("simulator", anchor: .top) }
                    try? await Task.sleep(for: .seconds(3))
                    price = d(DealCalculator.netPriceForPreset(10, referenceUnitPrice: referenceUnitPrice, quantity: input.quantity))
                    try? await Task.sleep(for: .seconds(2))
                    withAnimation(.easeInOut(duration: 0.65)) { proxy.scrollTo("comparison", anchor: .center) }
                    try? await Task.sleep(for: .seconds(3))
                    withAnimation(.easeInOut(duration: 0.65)) { proxy.scrollTo("coach", anchor: .top) }
                    return
                }
                try? await Task.sleep(for: .milliseconds(350))
                if ["simulator", "comparison", "coach"].contains(page) {
                    price = d(DealCalculator.netPriceForPreset(10, referenceUnitPrice: referenceUnitPrice, quantity: input.quantity))
                }
                proxy.scrollTo(page == "coach-format" ? "coach" : page, anchor: .top)
            }
            #endif
            }
        }
    }
    private func offerDetailField(label: String, example: String, text: Binding<String>, field: OfferDetailField) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.ink)
                .accessibilityHidden(true)
            TextField(label, text: text, prompt: Text(example).foregroundStyle(.secondary))
                .font(.body)
                .textContentType(field == .client ? .organizationName : nil)
                .textInputAutocapitalization(.words)
                .submitLabel(field == .client ? .next : .done)
                .onSubmit { focusedOfferDetail = field == .client ? .title : nil }
                .focused($focusedOfferDetail, equals: field)
                .accessibilityLabel(label)
                .accessibilityIdentifier(field == .client ? "offerClient" : "offerTitle")
        }
        .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 5)
        .background(AppTheme.insetSurface, in: RoundedRectangle(cornerRadius: 12))
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(AppTheme.accent.opacity(focusedOfferDetail == field ? 0.85 : 0.34),
                              lineWidth: focusedOfferDetail == field ? 2 : 1)
                .allowsHitTesting(false)
        }
        .contentShape(Rectangle())
        .onTapGesture { focusedOfferDetail = field }
    }

    private func decimalBinding(_ value: Binding<Double>) -> Binding<Decimal> {
        Binding(get: { Decimal(value.wrappedValue) }, set: { value.wrappedValue = d($0) })
    }

    private func amountField(_ title: String, value: Binding<Double>, field: AmountField) -> some View {
        HStack {
            Text(title).onTapGesture { focusedAmount = field }.accessibilityHidden(true)
            TextField(title, text: Binding(get: {
                let draft = field == .price ? priceEntry : costEntry
                if let draft { return draft }
                let decimal = NSDecimalNumber(value: value.wrappedValue).stringValue
                return decimal.replacingOccurrences(of: ".", with: Locale(identifier: languageCode).decimalSeparator ?? ".")
            }, set: { draft in
                if field == .price { priceEntry = draft } else { costEntry = draft }
                if let amount = DealCalculator.parseEnteredPrice(draft), d(amount).isFinite {
                    value.wrappedValue = d(amount)
                }
            }))
                .keyboardType(.decimalPad)
                .focused($focusedAmount, equals: field)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .frame(maxWidth: .infinity, minHeight: 44)
                .accessibilityLabel(title)
        }
    }

    private var sellingPriceAdjustments: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(l("Quick price adjustments", "Ajuster le prix rapidement", "Ajustes rápidos de precio"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            ViewThatFits(in: .horizontal) {
                HStack { adjustmentButtons([-100, -10, 10, 100]) }
                VStack(alignment: .leading) {
                    HStack { adjustmentButtons([-100, -10]) }
                    HStack { adjustmentButtons([10, 100]) }
                }
            }
            .buttonStyle(.bordered)
        }
    }

    @ViewBuilder private func adjustmentButtons(_ changes: [Int]) -> some View {
        ForEach(changes, id: \.self) { change in
            let value = (change < 0 ? "−" : "+") + money(Double(abs(change)), showDecimals: false)
            Button(value) {
                guard price.isFinite,
                      let amount = Decimal(string: String(price), locale: Locale(identifier: "en_US_POSIX")) else { return }
                focusedAmount = nil
                priceEntry = nil
                price = d(DealCalculator.adjustedSellingPrice(amount, delta: change))
            }
            .disabled(change < 0 && price <= 0)
            .accessibilityLabel(change < 0
                                ? l("Reduce selling price by ", "Baisser le prix de vente de ", "Reducir el precio de venta en ") + money(Double(-change), showDecimals: false)
                                : l("Increase selling price by ", "Augmenter le prix de vente de ", "Subir el precio de venta en ") + money(Double(change), showDecimals: false))
        }
    }

    private var discountShortcuts: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(l("Discount on list price", "Remise sur le prix catalogue", "Descuento sobre el precio de lista"))
                .font(.subheadline.weight(.semibold))
            ViewThatFits(in: .horizontal) {
                HStack { presetButtons }
                VStack(alignment: .leading) { presetButtons }
            }
            .buttonStyle(.bordered)
        }
        .disabled(referenceUnitPrice <= 0 || input.quantity <= 0)
    }

    @ViewBuilder private var presetButtons: some View {
        ForEach(discountPresets, id: \.self) { discount in
            let net = d(DealCalculator.netPriceForPreset(discount,
                                                         referenceUnitPrice: referenceUnitPrice,
                                                         quantity: input.quantity))
            let selected = abs(price - net) < 0.005
            Button {
                focusedAmount = nil
                priceEntry = nil
                price = net
            } label: {
                Label(percent(Double(discount)), systemImage: selected ? "checkmark.circle.fill" : "tag")
            }
            .accessibilityLabel(l("\(discount) percent discount", "Remise de \(discount) pour cent", "Descuento del \(discount) por ciento"))
            .accessibilityAddTraits(selected ? .isSelected : [])
        }
    }

    @ViewBuilder private var scenarios: some View {
        let p = d(result.netPrice)
        let c = originalCost
        let r = d(input.commissionRate)
        let t = d(input.minimumMarginRate)
        let factor = 1 - r - t
        if factor > 0 {
            let needed = max(p, (c / factor * 100).rounded(.up) / 100)
            scenario(l("Negotiate price", "Négocier le prix", "Negociar precio"), detail: money(needed), gain: needed * (1-r)-c) { reset(); price = needed }
        }
        if p > 0 && 1-t-c/p >= 0 {
            let rate = min(r, max(0, ((1-t-c/p)*10000).rounded(.down)/10000))
            scenario(l("Adjust commission", "Ajuster la commission", "Ajustar comisión"), detail: percent(rate*100), gain: p*(1-rate)-c) { reset(); commission = rate*100 }
        }
        if factor >= 0 && p > 0 {
            let needed = min(c, max(0, (p*factor*100).rounded(.down)/100))
            scenario(l("Negotiate supplier cost", "Négocier le coût fournisseur", "Negociar coste proveedor"), detail: money(needed), gain: p*(1-r)-needed) { reset(); cost = needed }
        }
        if factor <= 0 {
            Text(l("Reduce the combined commission and margin target first.", "Réduisez d’abord la commission ou l’objectif de marge.", "Reduce primero la comisión o el objetivo de margen.")).font(.subheadline)
        }
    }
    @ViewBuilder private var negotiationLevels: some View {
        let c = originalCost
        let r = d(input.commissionRate)
        let t = d(input.minimumMarginRate)
        let p = d(result.netPrice)
        let levels: [(String, Double)] = [
            (l("Prudent", "Prudent", "Prudente"), t),
            (l("Balanced (+2 margin points)", "Équilibré (+2 points de marge)", "Equilibrado (+2 puntos)"), t + 0.02),
            (l("Ambitious (+5 margin points)", "Ambitieux (+5 points de marge)", "Ambicioso (+5 puntos)"), t + 0.05)
        ]
        Text(l("Counteroffer levels", "Paliers de contre-offre", "Niveles de contraoferta")).font(.headline)
        ForEach(levels.indices, id: \.self) { i in
            let level = levels[i]
            let factor = 1 - r - level.1
            if factor > 0 {
                let proposed = max(0.01, p, (c / factor * 100).rounded(.up) / 100)
                scenario(level.0, detail: money(proposed), gain: proposed * (1-r)-c) {
                    reset(); target = level.1 * 100; price = proposed
                }
            }
        }
        Text(l("These are mathematical price targets, subject to client agreement.", "Ces prix cibles sont mathématiques et restent soumis à l’accord du client.", "Estos precios objetivo son matemáticos y requieren acuerdo del cliente.")).font(.caption).foregroundStyle(.secondary)
    }
    private func scenario(_ title: String, detail: String, gain: Double, action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            Text(detail).font(.title3.bold())
            metric(l("Projected profit", "Bénéfice projeté", "Beneficio previsto"), money(gain))
            Button(l("Simulate this scenario", "Simuler ce scénario", "Simular escenario"), action: action).buttonStyle(.bordered)
        }.padding(12).frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.insetSurface, in: RoundedRectangle(cornerRadius: 16))
    }
    private func panel<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14, content: content).padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 24))
    }
    private func metric(_ title: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) { Text(title).foregroundStyle(.secondary); Spacer(); Text(value).fontWeight(.semibold).monospacedDigit() }
    }
    private func control(_ title: String, value: Binding<Double>, upper: Double, display: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            metric(title, display)
            Slider(value: value, in: 0...max(upper, value.wrappedValue), step: 0.01).accessibilityLabel(title).accessibilityValue(display)
        }
    }
}


// The model explains deterministic calculations; it cannot edit the offer or execute actions.
private struct CoachSnapshot: Equatable {
    let language: String
    let currency: String
    let originalProfit: Double
    let price: Double
    let cost: Double
    let commission: Double
    let target: Double
    let profit: Double
    let margin: Double
    let floor: Double?
    let quantity: Int

    var promptFacts: String {
        """
        Currency: \(currency)
        Quantity: \(quantity)
        Total net selling price: \(price)
        Total cost: \(cost)
        Commission percent: \(commission)
        Target net margin percent: \(target)
        Original profit: \(originalProfit)
        Simulated profit: \(profit)
        Simulated net margin percent: \(margin)
        Minimum total price for target: \(floor.map { String($0) } ?? "unattainable at current rates")
        """
    }
}

private struct DealCoachView: View {
    let snapshot: CoachSnapshot
    @State private var priority = 0
    @State private var advice = ""
    @State private var request: UUID?
    @State private var busy = false
    @State private var failed = false

    private func l(_ en: String, _ fr: String, _ es: String) -> String {
        snapshot.language == "fr" ? fr : snapshot.language == "es" ? es : en
    }
    private var formattedAdvice: CoachStrategyText { CoachStrategyText(advice) }

    private var priorities: [String] {
        [l("General negotiation", "Négociation générale", "Negociación general"),
         l("Client has a tight budget", "Budget client serré", "Presupuesto ajustado"),
         l("Supplier cost negotiation", "Négociation fournisseur", "Negociación con proveedor"),
         l("Internal commission approval", "Validation interne de la commission", "Aprobación interna de comisión")]
    }
    private var fallback: String {
        if snapshot.price <= 0 {
            return l("Set a positive selling price before negotiating.", "Fixez un prix de vente positif avant de négocier.", "Fija un precio de venta positivo antes de negociar.")
        }
        if snapshot.profit < 0 {
            return l("Do not accept the loss as-is. Ask for a price increase, lower supplier cost or a commission adjustment. Offer a reduced scope if the client cannot increase their budget.", "N’acceptez pas cette perte en l’état. Négociez le prix, le coût fournisseur ou la commission. Proposez un périmètre réduit si le budget du client est fixe.", "No aceptes la pérdida tal cual. Negocia precio, coste o comisión. Propón un alcance reducido si el presupuesto es fijo.")
        }
        if snapshot.margin < snapshot.target {
            return l("The offer is profitable but below target. Make a conditional counteroffer and use the minimum price shown above as a guide.", "L’offre est rentable mais sous l’objectif. Formulez une contre-offre conditionnelle et appuyez-vous sur le prix minimum affiché.", "La oferta es rentable pero inferior al objetivo. Formula una contraoferta condicional usando el precio mínimo mostrado.")
        }
        return l("The simulated offer meets the margin target. Preserve that margin and trade any further discount for a concrete commitment.", "La simulation atteint l’objectif de marge. Préservez cette marge et conditionnez toute remise supplémentaire à un engagement concret.", "La simulación alcanza el objetivo. Conserva el margen y condiciona descuentos adicionales a un compromiso concreto.")
    }
    private var available: Bool {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            return SystemLanguageModel.default.isAvailable &&
                SystemLanguageModel.default.supportsLocale(Locale(identifier: snapshot.language))
        }
        #endif
        return false
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(l("Negotiation coach", "Coach de négociation", "Asistente de negociación"), systemImage: "text.bubble").font(.title2.bold())
            Text(fallback).foregroundStyle(.secondary)
            #if DEBUG
            if StoreCapture.screen == "coach-format" {
                CoachAdviceView(strategy: CoachStrategyText("""
                **DIAGNOSIS | Protect your net margin.**
                * LEVER | Ask for a volume commitment.
                LEVER | Offer a reduced scope.
                COUNTEROFFER | I can hold this price if we confirm volume.
                NEXT | Confirm the revised quote in writing.
                """), language: snapshot.language)
            }
            #endif
            Picker(l("Negotiation context", "Contexte de négociation", "Contexto de negociación"), selection: $priority) {
                ForEach(priorities.indices, id: \.self) { i in Text(priorities[i]).tag(i) }
            }
            if available {
                Text(l("Apple Intelligence · on-device", "Apple Intelligence · sur l’appareil", "Apple Intelligence · en el dispositivo")).font(.caption).foregroundStyle(.secondary)
                Button {
                    advice = ""; failed = false; busy = true; request = UUID()
                } label: {
                    HStack {
                        if busy { ProgressView() }
                        Text(l("Generate negotiation strategy", "Générer une stratégie de négociation", "Generar estrategia de negociación"))
                    }.frame(maxWidth: .infinity)
                }.buttonStyle(.borderedProminent).tint(AppTheme.actionFill).foregroundStyle(.white).controlSize(.large).disabled(busy || snapshot.price <= 0)
                if !formattedAdvice.lines.isEmpty {
                    CoachAdviceView(strategy: formattedAdvice, language: snapshot.language)
                    ShareLink(item: formattedAdvice.plainText(language: snapshot.language)) {
                        Label(l("Share strategy", "Partager la stratégie", "Compartir estrategia"), systemImage: "square.and.arrow.up")
                    }
                }
                if failed { Text(l("Generation unavailable. The calculated advice remains available.", "Génération indisponible. Les conseils calculés restent disponibles.", "Generación no disponible. Los consejos calculados siguen disponibles.")).font(.caption).foregroundStyle(.secondary) }
            } else {
                Text(l("Apple Intelligence is unavailable for this device, setting or language. The local calculation engine stays active.", "Apple Intelligence est indisponible pour cet appareil, ce réglage ou cette langue. Le moteur de calcul local reste actif.", "Apple Intelligence no está disponible para este dispositivo, ajuste o idioma. El motor local sigue activo.")).font(.caption).foregroundStyle(.secondary)
            }
            Text(l("AI suggestions are proposals, not forecasts of client acceptance. Verify them before negotiating.", "Les conseils IA sont des propositions, pas des prévisions d’acceptation. Vérifiez-les avant de négocier.", "Los consejos de IA son propuestas, no previsiones de aceptación. Verifícalos antes de negociar.")).font(.caption).foregroundStyle(.secondary)
        }
        .onChange(of: snapshot) { _, _ in invalidate() }
        .onChange(of: priority) { _, _ in invalidate() }
        .task(id: request) {
            guard let id = request else { return }
            await generate(id: id)
        }
    }
    private func invalidate() {
        request = nil; busy = false; failed = false; advice = ""
    }
    @MainActor private func generate(id: UUID) async {
        defer { if request == id { busy = false } }
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *), available {
            do {
                let lang = snapshot.language == "fr" ? "French" : snapshot.language == "es" ? "Spanish" : "English"
                let session = LanguageModelSession(instructions: """
                    You are a concise, ethical B2B negotiation coach. Explain supplied facts, never recalculate or invent numbers, client acceptance probabilities, market prices, promises or competitor facts. Do not disclose costs or commission to the client in the sample wording. Offer conditional proposals only. Respond only in \(lang). Under 140 words total. No Markdown, asterisks, heading symbols or numbering. Output exactly five lines in this format, replacing each description with your advice in \(lang):
                    DIAGNOSIS | short diagnosis
                    LEVER | first actionable option
                    LEVER | second actionable option
                    COUNTEROFFER | an example sentence without amounts
                    NEXT | one next step
                    Keep the labels on the left exactly as written; do not translate the labels.
                    """)
                let prompt = snapshot.promptFacts + "\nNegotiation context: " + priorities[priority]
                let response = try await session.respond(to: prompt)
                guard !Task.isCancelled, request == id else { return }
                advice = response.content
                if CoachStrategyText(advice).lines.isEmpty { failed = true }
            } catch {
                guard !Task.isCancelled, request == id else { return }
                failed = true
            }
            return
        }
        #endif
        if request == id { failed = true }
    }
}


private struct CoachAdviceView: View {
    let strategy: CoachStrategyText
    let language: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(strategy.lines.indices, id: \.self) { index in
                let line = strategy.lines[index]
                let groupChanged = index == 0 || strategy.lines[index - 1].kind != line.kind
                if groupChanged, let heading = CoachStrategyText.heading(for: line.kind, language: language) {
                    Text(verbatim: heading)
                        .font(.subheadline.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                }
                if line.kind == .heading {
                    Text(verbatim: line.text)
                        .font(.subheadline.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                } else if line.kind.isBullet {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("•").foregroundStyle(AppTheme.accent).accessibilityHidden(true)
                        Text(verbatim: line.text)
                    }
                } else if line.kind == .counteroffer {
                    Text(verbatim: line.text).italic()
                } else {
                    Text(verbatim: line.text)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(AppTheme.insetSurface, in: RoundedRectangle(cornerRadius: 16))
        .textSelection(.enabled)
    }
}


