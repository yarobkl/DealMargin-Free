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

struct CoachStrategyText {
    enum Kind: Equatable {
        case diagnosis, lever, counteroffer, next, heading, bullet, paragraph

        var fieldLabel: (en: String, fr: String, es: String)? {
            switch self {
            case .diagnosis: ("What the numbers say", "Ce que disent les chiffres", "Qué dicen las cifras")
            case .lever: ("Negotiation options", "Pistes de négociation", "Opciones de negociación")
            case .counteroffer: ("Suggested wording", "Formulation proposée", "Frase sugerida")
            case .next: ("Next step", "Prochaine étape", "Siguiente paso")
            default: nil
            }
        }

        var isBullet: Bool { self == .lever || self == .bullet }
    }

    struct Line: Equatable {
        let kind: Kind
        let text: String
    }

    let lines: [Line]

    init(_ raw: String) {
        let fields: [(String, Kind)] = [("DIAGNOSIS", .diagnosis), ("LEVER", .lever),
                                        ("COUNTEROFFER", .counteroffer), ("NEXT", .next)]
        lines = raw.components(separatedBy: .newlines).compactMap { line in
            let original = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if original.isEmpty { return nil }
            let hasHeadingPrefix = original.range(of: #"^#{1,6}\s+"#, options: .regularExpression) != nil
            let isStandaloneBold = (original.hasPrefix("**") && original.hasSuffix("**")) ||
                                   (original.hasPrefix("__") && original.hasSuffix("__"))
            let listMarker = #"^(?:[-+*−•]\s+|[0-9]{1,2}[.)]\s+)"#
            let isList = original.range(of: listMarker, options: .regularExpression) != nil
            let clean = original
                .replacingOccurrences(of: #"^\s{0,3}>+\s*"#, with: "", options: .regularExpression)
                .replacingOccurrences(of: #"^#{1,6}\s+"#, with: "", options: .regularExpression)
                .replacingOccurrences(of: listMarker, with: "", options: .regularExpression)
                .replacingOccurrences(of: #"\[([^\]]+)\]\([^)]*\)"#, with: "$1", options: .regularExpression)
                .replacingOccurrences(of: #"[*`~#]+"#, with: "", options: .regularExpression)
                .replacingOccurrences(of: #"(^|\s)__?(?=\S)|(?<=\S)__?(?=\s|$|[:;,.!?])"#, with: "$1", options: .regularExpression)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard !clean.isEmpty, clean.range(of: #"^[-–—_=]+$"#, options: .regularExpression) == nil else { return nil }
            for (key, kind) in fields {
                if let pattern = clean.range(of: "^" + key + #"\s*[|:]\s*"#, options: [.regularExpression, .caseInsensitive]) {
                    let content = String(clean[pattern.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
                    return content.isEmpty ? nil : Line(kind: kind, text: content)
                }
            }
            return Line(kind: isList ? .bullet : hasHeadingPrefix || isStandaloneBold ? .heading : .paragraph, text: clean)
        }
    }

    static func heading(for kind: Kind, language: String) -> String? {
        guard let title = kind.fieldLabel else { return nil }
        return language == "fr" ? title.fr : language == "es" ? title.es : title.en
    }

    func plainText(language: String) -> String {
        var paragraphs: [String] = []
        var previous: Kind?
        for line in lines {
            if previous != line.kind, let title = Self.heading(for: line.kind, language: language) {
                paragraphs.append(title)
            }
            paragraphs.append(line.kind.isBullet ? "• " + line.text : line.text)
            previous = line.kind
        }
        return paragraphs.joined(separator: "\n")
    }
}
