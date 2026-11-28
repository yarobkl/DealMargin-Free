import SwiftUI
import Charts

struct DealResultView: View {
    let input: DealInput
    let result: DealResult
    let onSave: (String) -> Void
    var languageCode: String = "en"
    @Environment(\.dismiss) private var dismiss
    @State private var dealName = ""
    @State private var price: Double = 0
    @State private var cost: Double = 0
    @State private var commission: Double = 0
    @State private var target: Double = 0

    private func l(_ en: String, _ fr: String, _ es: String) -> String {
        languageCode == "fr" ? fr : languageCode == "es" ? es : en
    }
    private func d(_ value: Decimal) -> Double { NSDecimalNumber(decimal: value).doubleValue }
    private var originalCost: Double { d(input.costPrice) * Double(input.quantity) }
    private var profit: Double { price * (1 - commission / 100) - cost }
    private var margin: Double { price > 0 ? profit / price * 100 : 0 }
    private var floorPrice: Double? {
        let factor = 1 - (commission + target) / 100
        return factor > 0 ? (cost / factor * 100).rounded(.up) / 100 : nil
    }
    private var statusColor: Color { profit < 0 || price <= 0 ? .red : margin < target ? .orange : .green }
    private func money(_ value: Double) -> String {
        value.formatted(.currency(code: input.currencyCode).locale(Locale(identifier: languageCode)))
    }
    private func percent(_ value: Double) -> String {
        (value / 100).formatted(.percent.precision(.fractionLength(1)).locale(Locale(identifier: languageCode)))
    }
    private func reset() {
        price = d(result.netPrice)
        cost = originalCost
        commission = d(input.commissionRate) * 100
        target = d(input.minimumMarginRate) * 100
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    panel {
                        Label(l("Original offer", "Offre initiale", "Oferta inicial"), systemImage: "chart.line.uptrend.xyaxis")
                            .font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                        Text(money(d(result.companyProfit))).font(.system(.largeTitle, design: .rounded).weight(.bold))
                            .foregroundStyle(result.companyProfit < 0 ? Color.red : Color.primary)
                        Text(tr(result.risk.rawValue, languageCode)).font(.caption.weight(.bold))
                            .foregroundStyle(result.risk == .risky ? Color.red : result.risk == .review ? Color.orange : Color.green)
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
                    }
                    panel {
                        Label(l("Smart simulator", "Simulateur intelligent", "Simulador inteligente"), systemImage: "slider.horizontal.3").font(.title2.bold())
                        control(l("Net selling price", "Prix net de vente", "Precio neto"), value: $price, upper: max(1, d(result.netPrice) * 3, originalCost * 3), display: money(price))
                        control(l("Total cost", "Coût total", "Coste total"), value: $cost, upper: max(1, originalCost * 2), display: money(cost))
                        control(tr("Commission", languageCode), value: $commission, upper: 100, display: percent(commission))
                        control(l("Net margin target", "Objectif de marge nette", "Objetivo de margen neto"), value: $target, upper: 100, display: percent(target))
                        Divider()
                        metric(l("Simulated profit", "Bénéfice simulé", "Beneficio simulado"), money(profit))
                        Text(percent(margin)).font(.largeTitle.bold()).foregroundStyle(statusColor)
                        Text(price <= 0 || profit < 0 ? l("Loss-making", "Déficitaire", "Deficitaria") : margin < target ? l("Below target", "Sous objectif", "Bajo objetivo") : l("Target reached", "Objectif atteint", "Objetivo alcanzado")).foregroundStyle(statusColor)
                        Chart {
                            BarMark(x: .value("Profit", d(result.companyProfit)), y: .value("Offer", l("Original", "Initiale", "Inicial"))).foregroundStyle(Color.secondary)
                            BarMark(x: .value("Profit", profit), y: .value("Offer", l("Simulation", "Simulation", "Simulación"))).foregroundStyle(statusColor)
                            RuleMark(x: .value("Zero", 0)).foregroundStyle(Color.secondary)
                        }.frame(height: 110).accessibilityLabel(l("Profit comparison", "Comparaison des bénéfices", "Comparación de beneficios"))
                        if let floorPrice {
                            metric(l("Minimum net price for target", "Prix net minimum pour l’objectif", "Precio neto mínimo para el objetivo"), money(floorPrice))
                        } else {
                            Text(l("Target cannot be reached with these rates.", "Objectif impossible avec ces taux.", "Objetivo imposible con estas tasas.")).foregroundStyle(.orange)
                        }
                        Button(l("Reset simulation", "Réinitialiser la simulation", "Restablecer simulación")) { reset() }.buttonStyle(.bordered)
                    }
                    panel {
                        TextField(tr("Deal name (optional)", languageCode), text: $dealName).textFieldStyle(.roundedBorder)
                        Button { onSave(dealName); dismiss() } label: {
                            Label(l("Save original offer", "Enregistrer l’offre initiale", "Guardar oferta inicial"), systemImage: "tray.and.arrow.down").frame(maxWidth: .infinity)
                        }.buttonStyle(.borderedProminent).controlSize(.large)
                    }
                }.padding()
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle(tr("Deal Result", languageCode))
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(tr("Close", languageCode)) { dismiss() } } }
            .onAppear { reset() }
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
    private func scenario(_ title: String, detail: String, gain: Double, action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            Text(detail).font(.title3.bold())
            metric(l("Projected profit", "Bénéfice projeté", "Beneficio previsto"), money(gain))
            Button(l("Simulate this scenario", "Simuler ce scénario", "Simular escenario"), action: action).buttonStyle(.bordered)
        }.padding(12).frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(uiColor: .tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
    }
    private func panel<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14, content: content).padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24))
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
