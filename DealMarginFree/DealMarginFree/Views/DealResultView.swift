import SwiftUI

struct DealResultView: View {
    let input: DealInput
    let result: DealResult
    let onSave: (String) -> Void
    var languageCode: String = "en"
    @Environment(\.dismiss) private var dismiss
    @State private var dealName = ""

    private var riskColor: Color {
        switch result.risk { case .safe: AppTheme.safe; case .review: AppTheme.review; case .risky: AppTheme.risky }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Text(tr(result.risk.rawValue, languageCode))
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(riskColor)
                    metric(tr("Net price", languageCode), result.netPrice)
                    metric(tr("Gross margin", languageCode), result.grossMargin)
                    metric(tr("Commission", languageCode), result.commissionAmount)
                    metric(tr("Company profit", languageCode), result.companyProfit)
                    Text(tr("Maximum safe discount", languageCode) + ": " + String(format: "%.1f%%", NSDecimalNumber(decimal: result.maxSafeDiscountRate * 100).doubleValue))
                        .font(.headline)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    TextField(tr("Deal name (optional)", languageCode), text: $dealName)
                        .textFieldStyle(.roundedBorder)
                    Button(tr("Save deal", languageCode)) {
                        onSave(dealName)
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
            }
            .navigationTitle(tr("Deal Result", languageCode))
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(tr("Close", languageCode)) { dismiss() } } }
        }
    }

    private func metric(_ title: String, _ value: Decimal) -> some View {
        HStack { Text(title); Spacer(); Text(value, format: .currency(code: input.currencyCode)).fontWeight(.semibold) }
    }
}
