import UIKit
import XCTest
@testable import IPagingViewDemo

/// Verifies the Example's public integration catalog.
final class DemoCatalogTests: XCTestCase {

    /// Confirms that both list implementations expose all four scenarios.
    @MainActor
    func testMenuExposesTwoListModesAndFourScenarios() throws {
        let menu = MenuViewController()
        menu.loadViewIfNeeded()

        let segmented = try XCTUnwrap(menu.navigationItem.titleView as? UISegmentedControl)
        XCTAssertEqual(segmented.numberOfSegments, 2)
        XCTAssertEqual(segmented.titleForSegment(at: 0), "UIView")
        XCTAssertEqual(segmented.titleForSegment(at: 1), "UIViewController")
        XCTAssertEqual(menu.tableView(menu.tableView, numberOfRowsInSection: 0), 4)
    }
}
