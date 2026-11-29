import Foundation
import SwiftData

enum DealRisk: String, Codable, CaseIterable {
    case safe = "SAFE"
    case review = "REVIEW"
    case risky = "RISKY"
}

@Model
final class Deal {
    var id: UUID
    var createdAt: Date
    var name: String
    var currencyCode: String
    var listPrice: Decimal
    var costPrice: Decimal
    var quantity: Int
    var discountRate: Decimal
    var commissionRate: Decimal
    var minimumMarginRate: Decimal
    var netPrice: Decimal
    var grossMargin: Decimal
    var commissionAmount: Decimal
    var companyProfit: Decimal
    var maxSafeDiscountRate: Decimal
    var riskRawValue: String
    // Older saved simulations did not preserve the original catalogue price.
    var discountReferenceUnitPrice: Decimal? = nil
    var clientName: String? = nil

    init(input: DealInput, result: DealResult, name: String = "", discountReferenceUnitPrice: Decimal? = nil, clientName: String? = nil) {
        self.id = UUID()
        self.createdAt = .now
        self.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let client = (clientName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        self.clientName = client.isEmpty ? nil : client
        self.currencyCode = input.currencyCode
        self.listPrice = input.listPrice
        self.costPrice = input.costPrice
        self.quantity = input.quantity
        self.discountRate = input.discountRate
        self.commissionRate = input.commissionRate
        self.minimumMarginRate = input.minimumMarginRate
        self.netPrice = result.netPrice
        self.grossMargin = result.grossMargin
        self.commissionAmount = result.commissionAmount
        self.companyProfit = result.companyProfit
        self.maxSafeDiscountRate = result.maxSafeDiscountRate
        self.riskRawValue = result.risk.rawValue
        self.discountReferenceUnitPrice = discountReferenceUnitPrice
    }

    var savedInput: DealInput {
        DealInput(currencyCode: currencyCode, listPrice: listPrice, costPrice: costPrice,
                  quantity: quantity, discountRate: discountRate, commissionRate: commissionRate,
                  minimumMarginRate: minimumMarginRate)
    }

    var risk: DealRisk { DealRisk(rawValue: riskRawValue) ?? .review }
}
