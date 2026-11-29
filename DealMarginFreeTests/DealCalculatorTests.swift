import SwiftData
import XCTest
@testable import DealMarginFree

final class DealCalculatorTests: XCTestCase {
    func testSafeDeal() {
        let input = DealInput(listPrice: 100, costPrice: 40, quantity: 1, discountRate: 0.10, commissionRate: 0.05, minimumMarginRate: 0.20)
        let result = DealCalculator().calculate(input)
        XCTAssertEqual(result.netPrice, 90)
        XCTAssertEqual(result.companyProfit, 45.5)
        XCTAssertEqual(result.risk, .safe)
    }

    func testRiskyDealBelowMinimumMargin() {
        let input = DealInput(listPrice: 100, costPrice: 80, quantity: 1, discountRate: 0.30, commissionRate: 0.05, minimumMarginRate: 0.20)
        XCTAssertEqual(DealCalculator().calculate(input).risk, .risky)
    }
    func testCommissionCanMakeGrosslyProfitableOfferRisky() {
        let input = DealInput(listPrice: 100, costPrice: 70, quantity: 1, discountRate: 0, commissionRate: 0.15, minimumMarginRate: 0.20)
        let result = DealCalculator().calculate(input)
        XCTAssertEqual(result.grossMargin, 30)
        XCTAssertEqual(result.companyProfit, 15)
        XCTAssertEqual(result.risk, .risky)
    }

    func testTestFlightExample() {
        let input = DealInput(listPrice: 1152, costPrice: 1080, quantity: 1, discountRate: 0, commissionRate: 0.15, minimumMarginRate: 0.20)
        let result = DealCalculator().calculate(input)
        XCTAssertEqual(result.grossMargin, 72)
        XCTAssertEqual(result.commissionAmount, Decimal(string: "172.80")!)
        XCTAssertEqual(result.companyProfit, Decimal(string: "-100.80")!)
        XCTAssertEqual(result.risk, .risky)
    }

    func testRoundedUpCounterofferMeetsTarget() {
        let input = DealInput(listPrice: Decimal(string: "1661.54")!, costPrice: 1080, quantity: 1, discountRate: 0, commissionRate: 0.15, minimumMarginRate: 0.20)
        let result = DealCalculator().calculate(input)
        XCTAssertGreaterThanOrEqual(result.companyProfit / result.netPrice, 0.20)
        XCTAssertNotEqual(result.risk, .risky)
    }

    @MainActor
    func testOlderSavedOfferRehydratesWithoutUsingNewDefaults() throws {
        let container = try ModelContainer(for: Deal.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = container.mainContext
        let calculator = DealCalculator()
        let saved = DealInput(currencyCode: "EUR", listPrice: 10000, costPrice: 6000, quantity: 1,
                              discountRate: 0.05, commissionRate: 0.05, minimumMarginRate: 0.25)
        context.insert(Deal(input: saved, result: calculator.calculate(saved), name: "Reference"))
        try context.save()
        let reader = ModelContext(container)
        let persisted = try XCTUnwrap(reader.fetch(FetchDescriptor<Deal>()).first)
        XCTAssertNil(persisted.discountReferenceUnitPrice)
        XCTAssertNil(persisted.clientName)
        XCTAssertEqual(persisted.savedInput, saved)
        XCTAssertEqual(calculator.calculate(persisted.savedInput).companyProfit, 3025)
        XCTAssertEqual(DealCalculator.netPriceForPreset(10, referenceUnitPrice: persisted.savedInput.listPrice,
                                                       quantity: persisted.savedInput.quantity), 9000)
    }

    func testDiscountPresetsAlwaysUseCatalogueNotPreviousOffer() {
        let calculator = DealCalculator()
        for (percent, expectedPrice, expectedProfit, expectedRisk) in
            [(5, 9500, 3025, DealRisk.safe), (10, 9000, 2550, .review), (15, 8500, 2075, .risky)] {
            let net = DealCalculator.netPriceForPreset(percent, referenceUnitPrice: 5000, quantity: 2)
            XCTAssertEqual(net, Decimal(expectedPrice))
            let result = calculator.calculate(DealInput(currencyCode: "EUR", listPrice: net / 2,
                                                        costPrice: 3000, quantity: 2, discountRate: 0,
                                                        commissionRate: 0.05, minimumMarginRate: 0.25))
            XCTAssertEqual(result.companyProfit, Decimal(expectedProfit))
            XCTAssertEqual(result.risk, expectedRisk)
        }
    }

    func testSavedSimulationRetainsItsCatalogueReferenceIndependentlyOfItsPrice() {
        let input = DealInput(currencyCode: "EUR", listPrice: 9000, costPrice: 6000, quantity: 1,
                              discountRate: 0, commissionRate: 0.05, minimumMarginRate: 0.25)
        let record = Deal(input: input, result: DealCalculator().calculate(input),
                          discountReferenceUnitPrice: 10000)
        XCTAssertEqual(record.savedInput.listPrice, 9000)
        XCTAssertEqual(DealCalculator.netPriceForPreset(5, referenceUnitPrice: record.discountReferenceUnitPrice ?? record.savedInput.listPrice,
                                                       quantity: record.savedInput.quantity), 9500)
    }

    @MainActor
    func testClientAndTitleSurviveReloadAndSavingAResumedOffer() throws {
        let container = try ModelContainer(for: Deal.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = container.mainContext
        let input = DealInput(currencyCode: "EUR", listPrice: 10000, costPrice: 6000, quantity: 1,
                              discountRate: 0.05, commissionRate: 0.05, minimumMarginRate: 0.25)
        let result = DealCalculator().calculate(input)
        context.insert(Deal(input: input, result: result, name: " Équipement ", clientName: " Société Exemple "))
        context.insert(Deal(input: input, result: result, name: "   ", clientName: "  "))
        try context.save()

        let reader = ModelContext(container)
        let records = try reader.fetch(FetchDescriptor<Deal>())
        let saved = try XCTUnwrap(records.first { $0.name == "Équipement" })
        let anonymous = try XCTUnwrap(records.first { $0.name.isEmpty })
        XCTAssertEqual(saved.clientName, "Société Exemple")
        XCTAssertNil(anonymous.clientName)

        reader.insert(Deal(input: saved.savedInput, result: result, name: saved.name, clientName: saved.clientName))
        try reader.save()
        let copies = try ModelContext(container).fetch(FetchDescriptor<Deal>())
            .filter { $0.name == "Équipement" && $0.clientName == "Société Exemple" }
        XCTAssertEqual(copies.count, 2)
    }

    func testPriceTypingAcceptsDecimalCommaAndPointWithoutParsingInvalidData() {
        XCTAssertEqual(DealCalculator.parseEnteredPrice("1250,75"), 1250.75)
        XCTAssertEqual(DealCalculator.parseEnteredPrice("1250.75"), 1250.75)
        XCTAssertEqual(DealCalculator.parseEnteredPrice("0"), 0)
        for invalid in ["", "-10", "12,50.60", "12x", "1 250,50"] {
            XCTAssertNil(DealCalculator.parseEnteredPrice(invalid), invalid)
        }
    }

    func testEditingKeepsSavedOfferIdentityAndRestoresVerbatimInputs() {
        var input = DealInput(currencyCode: "EUR", listPrice: 10000, costPrice: 6000, quantity: 1,
                              discountRate: 0.05, commissionRate: 0.05, minimumMarginRate: 0.25)
        let engine = DealCalculator()
        let record = Deal(input: input, result: engine.calculate(input), name: "Cuisine", clientName: "Client démo")
        let id = record.id
        input.listPrice = 12000
        input.costPrice = 6800
        record.apply(input: input, result: engine.calculate(input), name: record.name,
                     clientName: record.clientName, discountReferenceUnitPrice: nil)
        XCTAssertEqual(record.id, id)
        XCTAssertEqual(record.savedInput, input)
        XCTAssertEqual(record.name, "Cuisine")
        XCTAssertEqual(record.clientName, "Client démo")
    }

    func testSystemLanguageAndExplicitPreferenceResolveIndependently() {
        XCTAssertEqual(AppSettings.resolveLanguage("system", preferredLanguages: ["fr-FR", "en-US"]), "fr")
        XCTAssertEqual(AppSettings.resolveLanguage("system", preferredLanguages: ["en-GB", "fr-FR"]), "en")
        XCTAssertEqual(AppSettings.resolveLanguage("system", preferredLanguages: ["de-DE", "es-MX"]), "es")
        XCTAssertEqual(AppSettings.resolveLanguage("system", preferredLanguages: ["de-DE"]), "en")
        XCTAssertEqual(AppSettings.resolveLanguage("fr", preferredLanguages: ["en-US"]), "fr")
    }

    func testQuickSellingPriceAdjustmentPreservesDecimalsAndClampsAtZero() {
        let amount = Decimal(string: "9145.72")!
        XCTAssertEqual(DealCalculator.adjustedSellingPrice(amount, delta: -100), Decimal(string: "9045.72"))
        XCTAssertEqual(DealCalculator.adjustedSellingPrice(amount, delta: 10), Decimal(string: "9155.72"))
        XCTAssertEqual(DealCalculator.adjustedSellingPrice(9.99, delta: -10), 0)
        XCTAssertEqual(DealCalculator.adjustedSellingPrice(0, delta: 100), 100)
    }

    func testCoachUsesNativeRolesAndSharesWithoutMarkdownInFrench() {
        let strategy = CoachStrategyText("""
        **DIAGNOSIS:** La marge tient.
        * LEVER | **Proposez** un engagement.
        LEVER | Réduisez le périmètre.
        COUNTEROFFER | « Je peux maintenir ce prix. »
        NEXT | Confirmez le volume.
        """)
        XCTAssertEqual(strategy.lines.map(\.kind), [.diagnosis, .lever, .lever, .counteroffer, .next])
        XCTAssertEqual(strategy.lines[1].text, "Proposez un engagement.")
        let shared = strategy.plainText(language: "fr")
        XCTAssertTrue(shared.contains("Pistes de négociation\n• Proposez"))
        XCTAssertFalse(shared.contains("*"))
        XCTAssertFalse(shared.contains("LEVER"))
    }

    func testCoachFallbackFormattingPreservesWordsInMalformedEnglishOutput() {
        let strategy = CoachStrategyText("## Diagnosis\n* Protect the **floor**.\n2. Ask for volume.\n***\nPlain advice.")
        XCTAssertEqual(strategy.lines.map(\.kind), [.heading, .bullet, .bullet, .paragraph])
        XCTAssertEqual(strategy.lines.map(\.text), ["Diagnosis", "Protect the floor.", "Ask for volume.", "Plain advice."])
    }
}
