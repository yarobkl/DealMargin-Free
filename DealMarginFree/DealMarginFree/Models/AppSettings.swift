import Foundation
import SwiftData

@Model
final class AppSettings {
    var languageCode: String
    var currencyCode: String
    var minimumMarginRate: Decimal
    var commissionRate: Decimal

    init(languageCode: String = "en", currencyCode: String = "USD", minimumMarginRate: Decimal = 0.20, commissionRate: Decimal = 0.05) {
        self.languageCode = languageCode
        self.currencyCode = currencyCode
        self.minimumMarginRate = minimumMarginRate
        self.commissionRate = commissionRate
    }
}
