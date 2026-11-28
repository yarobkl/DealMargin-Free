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
}
