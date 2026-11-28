import SwiftUI

struct DealResultView: View {
    let input: DealInput
    let result: DealResult
    let onSave: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var dealName = ""

    private var riskColor: Color {
        switch result.risk { case .safe: AppTheme.safe; case .review: AppTheme.review; case .risky: AppTheme.risky }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Text(result.risk.rawValue)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(riskColor)
                    metric("Net price", result.netPrice)
                    metric("Gross margin", result.grossMargin)
                    metric("Commission", result.commissionAmount)
                    metric("Company profit", result.companyProfit)
                    Text("Maximum safe discount: \(NSDecimalNumber(decimal: result.maxSafeDiscountRate * 100).doubleValue, specifier: "%.1f")%")
                        .font(.headline)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    TextField("Deal name (optional)", text: $dealName)
                        .textFieldStyle(.roundedBorder)
                    Button("Save deal") {
                        onSave(dealName)
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
            }
            .navigationTitle("Deal Result")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
    }

    private func metric(_ title: String, _ value: Decimal) -> some View {
        HStack { Text(title); Spacer(); Text(value, format: .number.precision(.fractionLength(2))).fontWeight(.semibold) }
    }
}
