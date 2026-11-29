import Foundation

struct DealInput: Equatable {
    var currencyCode: String = "USD"
    var listPrice: Decimal
    var costPrice: Decimal
    var quantity: Int
    var discountRate: Decimal
    var commissionRate: Decimal
    var minimumMarginRate: Decimal
}

struct DealResult: Equatable {
    var netPrice: Decimal
    var grossMargin: Decimal
    var marginRate: Decimal
    var commissionAmount: Decimal
    var companyProfit: Decimal
    var maxSafeDiscountRate: Decimal
    var risk: DealRisk
}

struct DealCalculator {
    /// Accept the decimal comma or point, but reject ambiguous grouping and partial parses.
    static func parseEnteredPrice(_ text: String) -> Decimal? {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard value.range(of: #"^[0-9]+([,.][0-9]+)?$"#, options: .regularExpression) != nil else { return nil }
        return Decimal(string: value.replacingOccurrences(of: ",", with: "."), locale: Locale(identifier: "en_US_POSIX"))
    }

    /// Apply an absolute adjustment in the active currency, without touching any fractional part.
    static func adjustedSellingPrice(_ current: Decimal, delta: Int) -> Decimal {
        max(0, current + Decimal(delta))
    }

    /// A preset is an absolute discount on the catalogue total, never on the current simulation.
    static func netPriceForPreset(_ percent: Int, referenceUnitPrice: Decimal, quantity: Int) -> Decimal {
        let rate = Decimal(min(max(percent, 0), 100)) / 100
        return max(referenceUnitPrice, 0) * Decimal(max(quantity, 0)) * (1 - rate)
    }

    func calculate(_ input: DealInput) -> DealResult {
        let quantity = Decimal(max(input.quantity, 0))
        let grossPrice = input.listPrice * quantity
        let totalCost = input.costPrice * quantity
        let discountAmount = grossPrice * input.discountRate
        let netPrice = max(grossPrice - discountAmount, 0)
        let grossMargin = netPrice - totalCost
        let marginRate = netPrice > 0 ? grossMargin / netPrice : 0
        let commissionAmount = netPrice * input.commissionRate
        let companyProfit = grossMargin - commissionAmount

        // Solve net price × (1 − commission) − total cost >= net price × minimum margin.
        let denominator = 1 - input.commissionRate - input.minimumMarginRate
        let minimumNetPrice = denominator > 0 ? totalCost / denominator : grossPrice
        let safeNetPrice = min(max(minimumNetPrice, 0), grossPrice)
        let maxSafeDiscountRate = grossPrice > 0 ? max(0, 1 - safeNetPrice / grossPrice) : 0

        let netMarginRate = netPrice > 0 ? companyProfit / netPrice : 0
        let risk: DealRisk
        if netPrice <= 0 || netMarginRate < input.minimumMarginRate || companyProfit < 0 {
            risk = .risky
        } else if netMarginRate < input.minimumMarginRate + 0.05 || input.discountRate > maxSafeDiscountRate * 0.9 {
            risk = .review
        } else {
            risk = .safe
        }

        return DealResult(
            netPrice: netPrice,
            grossMargin: grossMargin,
            marginRate: marginRate,
            commissionAmount: commissionAmount,
            companyProfit: companyProfit,
            maxSafeDiscountRate: maxSafeDiscountRate,
            risk: risk
        )
    }
}
