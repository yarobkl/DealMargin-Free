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

    init(input: DealInput, result: DealResult, name: String = "") {
        self.id = UUID()
        self.createdAt = .now
        self.name = name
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
    }

    var risk: DealRisk { DealRisk(rawValue: riskRawValue) ?? .review }
}
