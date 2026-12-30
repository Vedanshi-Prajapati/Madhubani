import XCTest

final class artformUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testCreateDrawAndSaveToGallery() throws {
        let app = XCUIApplication()
        app.launch()

        // Complete onboarding if shown on first launch.
        let stepInside = app.buttons["STEP INSIDE"]
        if stepInside.waitForExistence(timeout: 3) {
            stepInside.tap()
        }

        // Open the Create (Free Draw) tab.
        let createTab = app.buttons["Create"]
        XCTAssertTrue(createTab.waitForExistence(timeout: 5))
        createTab.tap()

        // Draw a stroke across the canvas.
        let canvas = app.otherElements["Drawing canvas"]
        XCTAssertTrue(canvas.waitForExistence(timeout: 5))
        let start = canvas.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.4))
        let end = canvas.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.6))
        start.press(forDuration: 0.1, thenDragTo: end)

        // Save to Gallery.
        let saveButton = app.buttons["Save artwork to Gallery"]
        XCTAssertTrue(saveButton.waitForExistence(timeout: 3))
        XCTAssertTrue(saveButton.isEnabled)
        saveButton.tap()

        // Switch to Gallery and verify the saved artwork appears.
        let galleryTab = app.buttons["Gallery"]
        XCTAssertTrue(galleryTab.waitForExistence(timeout: 3))
        galleryTab.tap()

        let freeDrawCard = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Free Draw")).firstMatch
        XCTAssertTrue(freeDrawCard.waitForExistence(timeout: 5))
    }

    @MainActor
    func testLaunchPerformance() throws {
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }
}
