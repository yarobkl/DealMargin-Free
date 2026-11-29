import Foundation
import SwiftData

@Model
final class AppSettings {
    var languageCode: String
    var currencyCode: String
    var minimumMarginRate: Decimal
    var commissionRate: Decimal

    var displayLanguageCode: String {
        Self.resolveLanguage(languageCode, preferredLanguages: Locale.preferredLanguages)
    }

    static func resolveLanguage(_ chosen: String, preferredLanguages: [String]) -> String {
        let supported = ["en", "fr", "es"]
        if supported.contains(chosen) { return chosen }
        for preference in preferredLanguages {
            let tag = preference.replacingOccurrences(of: "_", with: "-").lowercased()
            if let code = tag.split(separator: "-").first.map(String.init), supported.contains(code) {
                return code
            }
        }
        return "en"
    }

    init(languageCode: String = "system", currencyCode: String = "USD", minimumMarginRate: Decimal = 0.20, commissionRate: Decimal = 0.05) {
        self.languageCode = languageCode
        self.currencyCode = currencyCode
        self.minimumMarginRate = minimumMarginRate
        self.commissionRate = commissionRate
    }
}
