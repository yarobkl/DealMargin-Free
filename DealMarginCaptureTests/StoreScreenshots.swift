import XCTest

final class StoreScreenshots: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    @MainActor private func capture(_ page: String, label: String, file: String) {
        let app = XCUIApplication()
        app.launchArguments = ["-store-capture", page, "-store-language", "en"]
        app.launch()
        let expected = app.staticTexts.containing(NSPredicate(format: "label CONTAINS[c] %@", label)).firstMatch
        XCTAssertTrue(expected.waitForExistence(timeout: 12), "Expected real app screen: \(label)")
        let visible = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: expected)
        XCTAssertEqual(XCTWaiter.wait(for: [visible], timeout: 8), .completed, "Screen section was not visible: \(label)")
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = file
        shot.lifetime = .keepAlways
        add(shot)
        app.terminate()
    }

    @MainActor func test01Welcome() { capture("welcome", label: "Know your deal", file: "01-welcome-en") }
    @MainActor func test02NewOffer() { capture("new", label: "Deal inputs", file: "02-new-offer-en") }
    @MainActor func test03SavedOffers() { capture("saved", label: "Showroom equipment", file: "03-saved-offers-en") }
    @MainActor func test04Settings() { capture("settings", label: "Privacy", file: "04-settings-en") }
    @MainActor func test05Result() { capture("result", label: "Original offer", file: "05-result-en") }
    @MainActor func test06DealIntelligence() { capture("intelligence", label: "Deal Intelligence", file: "06-intelligence-en") }
    @MainActor func test07Simulator() { capture("simulator", label: "Smart simulator", file: "07-simulator-en") }
    @MainActor func test08Comparison() { capture("comparison", label: "Minimum net price for target", file: "08-comparison-en") }
    @MainActor func test09Coach() { capture("coach", label: "Negotiation coach", file: "09-coach-en") }

    @MainActor func test10NumericKeyboardAdvancesThroughNewOffer() {
        let app = XCUIApplication()
        app.launchArguments = ["-store-capture", "keyboard", "-store-language", "en"]
        app.launch()
        let list = app.textFields["offerListPrice"]
        let cost = app.textFields["offerCostPrice"]
        let quantity = app.textFields["offerQuantity"]
        let step = app.buttons["offerKeyboardAdvance"].firstMatch
        XCTAssertTrue(list.waitForExistence(timeout: 10))
        list.tap()
        app.typeText("10000")
        XCTAssertEqual(list.value as? String, "10000")
        XCTAssertTrue(step.waitForExistence(timeout: 6))
        XCTAssertEqual(step.label, "Next")
        step.tap()
        app.typeText("6000")
        XCTAssertEqual(cost.value as? String, "6000")
        XCTAssertEqual(step.label, "Next")
        step.tap()
        app.typeText(XCUIKeyboardKey.delete.rawValue + "2")
        XCTAssertEqual(quantity.value as? String, "2")
        XCTAssertEqual(step.label, "Done")
        step.tap()
        XCTAssertFalse(app.keyboards.firstMatch.exists)
        app.terminate()
    }

    @MainActor func test11NumericKeyboardAdvancesWhenEditingSavedOffer() {
        let app = XCUIApplication()
        app.launchArguments = ["-store-capture", "saved", "-store-language", "en"]
        app.launch()
        let offer = app.buttons.matching(identifier: "editSavedOffer").firstMatch
        XCTAssertTrue(offer.waitForExistence(timeout: 10))
        offer.tap()
        let list = app.textFields["offerListPrice"]
        let cost = app.textFields["offerCostPrice"]
        let step = app.buttons["offerKeyboardAdvance"].firstMatch
        XCTAssertTrue(list.waitForExistence(timeout: 8))
        let oldCost = cost.value as? String
        list.tap()
        XCTAssertTrue(step.waitForExistence(timeout: 6))
        step.tap()
        app.typeText("7")
        XCTAssertNotEqual(cost.value as? String, oldCost)
        step.tap()
        XCTAssertEqual(step.label, "Done")
        step.tap()
        XCTAssertFalse(app.keyboards.firstMatch.exists)
        app.terminate()
    }

    @MainActor func test12CoachDisplaysNativeFormatting() {
        let app = XCUIApplication()
        app.launchArguments = ["-store-capture", "coach-format", "-store-language", "en"]
        app.launch()
        let heading = app.staticTexts["What the numbers say"]
        XCTAssertTrue(heading.waitForExistence(timeout: 12))
        XCTAssertTrue(app.staticTexts["Protect your net margin."].exists)
        XCTAssertTrue(app.staticTexts["Ask for a volume commitment."].exists)
        let syntax = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "**DIAGNOSIS"))
        XCTAssertEqual(syntax.count, 0)
        let visible = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: heading)
        XCTAssertEqual(XCTWaiter.wait(for: [visible], timeout: 8), .completed)
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "12-coach-clean-strategy-en"
        shot.lifetime = .keepAlways
        add(shot)
        app.terminate()
    }

    @MainActor func test13OfferDetailsUseVisibleOptionalInputFields() {
        let app = XCUIApplication()
        app.launchArguments = ["-store-capture", "save", "-store-language", "en"]
        app.launch()
        let heading = app.staticTexts["Offer details"]
        XCTAssertTrue(heading.waitForExistence(timeout: 12))
        let client = app.textFields["offerClient"]
        let title = app.textFields["offerTitle"]
        XCTAssertTrue(client.exists)
        XCTAssertTrue(title.exists)
        XCTAssertTrue(client.label.contains("optional"))
        XCTAssertTrue(title.label.contains("optional"))
        client.tap()
        client.typeText("Horizon Studio")
        XCTAssertEqual(client.value as? String, "Horizon Studio")
        title.tap()
        title.typeText("Showroom equipment")
        XCTAssertEqual(title.value as? String, "Showroom equipment")
        app.terminate()
    }

    @MainActor func test14PrivacyPolicyIsAccessibleInSettings() {
        let app = XCUIApplication()
        app.launchArguments = ["-store-capture", "settings", "-store-language", "en"]
        app.launch()
        let link = app.descendants(matching: .any).matching(identifier: "dealMarginPrivacyPolicy").firstMatch
        XCTAssertTrue(link.waitForExistence(timeout: 12))
        if !link.isHittable { app.swipeUp() }
        XCTAssertTrue(link.isHittable)
        XCTAssertEqual(link.label, "Privacy policy")
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "14-settings-policy-en"
        shot.lifetime = .keepAlways
        add(shot)
        app.terminate()
    }
}
