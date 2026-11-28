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
}
