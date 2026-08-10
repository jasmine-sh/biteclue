//
//  SearchNavigationTests.swift
//  biteclueUITests
//
//  Regression test for a bug where tapping a food search result silently
//  failed to navigate to the product detail screen. Root cause:
//  NavigationLink's push and .searchable's search-dismiss transition were
//  firing in the same run loop turn, and UIKit dropped the push. See the
//  fix and full explanation in FoodSearchView.swift.
//
//  Uses MockFoodService (via the `-UITestMockFoodService` launch argument)
//  instead of the live Open Food Facts API, so this test is fast,
//  deterministic, and doesn't depend on network/rate limits.
//

import XCTest

final class SearchNavigationTests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testSearchResultTapNavigatesToProductDetail() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-hasCompletedOnboarding", "true", "-UITestMockFoodService"]
        app.launch()

        if app.buttons["Skip"].waitForExistence(timeout: 2) {
            app.buttons["Skip"].tap()
        }

        let logTab = app.tabBars.buttons["Log"]
        XCTAssertTrue(logTab.waitForExistence(timeout: 5), "Log tab not found")
        logTab.tap()

        let searchByName = app.staticTexts["Search by Name"]
        XCTAssertTrue(searchByName.waitForExistence(timeout: 5), "Search by Name row not found")
        searchByName.tap()

        let searchField = app.searchFields.firstMatch
        XCTAssertTrue(searchField.waitForExistence(timeout: 5), "Search field not found")
        searchField.tap()
        searchField.typeText("mock")

        let firstResult = app.cells.firstMatch
        XCTAssertTrue(firstResult.waitForExistence(timeout: 10), "No search results appeared")

        // Let the debounced search settle before interacting, matching how
        // a real user would pause after seeing results appear.
        sleep(1)
        firstResult.tap()

        let logButton = app.buttons["Log This Food"]
        XCTAssertTrue(logButton.waitForExistence(timeout: 5), "Tapping a search result did not navigate to ProductDetailView")
    }

    /// Regression test: with no logged foods yet, the search List has no
    /// rows/sections before the user types anything. `.searchable` with
    /// `.automatic` placement could silently fail to visually render the
    /// search bar in that state — `.exists` alone doesn't catch this since
    /// it doesn't require the element to be visible/hittable, only present
    /// in the accessibility tree. Fixed by forcing
    /// `.navigationBarDrawer(displayMode: .always)`.
    @MainActor
    func testSearchFieldVisibleWithNoLoggedFoods() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-hasCompletedOnboarding", "true", "-UITestMockFoodService"]
        app.launch()

        if app.buttons["Skip"].waitForExistence(timeout: 2) {
            app.buttons["Skip"].tap()
        }

        let logTab = app.tabBars.buttons["Log"]
        XCTAssertTrue(logTab.waitForExistence(timeout: 5), "Log tab not found")
        logTab.tap()

        let searchByName = app.staticTexts["Search by Name"]
        XCTAssertTrue(searchByName.waitForExistence(timeout: 5), "Search by Name row not found")
        searchByName.tap()

        let searchField = app.searchFields.firstMatch
        XCTAssertTrue(searchField.waitForExistence(timeout: 5), "Search field not found")
        XCTAssertTrue(searchField.isHittable, "Search field exists but isn't visually hittable")

        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.lifetime = .keepAlways
        attachment.name = "SearchScreenEmptyState"
        add(attachment)
    }
}
