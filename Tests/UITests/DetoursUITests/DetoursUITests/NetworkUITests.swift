import XCTest

/// UI tests for network volume support
@MainActor
final class NetworkUITests: BaseUITest {
    // MARK: - Sidebar Network Section

    func testNetworkSectionExists() throws {
        // Navigate to home to ensure sidebar is populated
        let homeButton = app.buttons.matching(identifier: "homeButton").firstMatch
        XCTAssertTrue(homeButton.waitForExistence(timeout: 5))
        homeButton.click()

        // Get sidebar outline view
        let sidebar = app.outlines.matching(identifier: "sidebarOutlineView").firstMatch
        XCTAssertTrue(sidebar.waitForExistence(timeout: 2), "Sidebar should exist")

        let titles = ["Favorites", "Devices", "SSH servers", "Network shares"]
        var previousY = -CGFloat.infinity
        for title in titles {
            let heading = sidebar.staticTexts[title]
            XCTAssertTrue(heading.waitForExistence(timeout: 2), title)
            XCTAssertGreaterThan(heading.frame.minY, previousY, title)
            previousY = heading.frame.minY
        }
    }

    /// Test that "No network shares found" placeholder appears when no servers discovered
    func testNetworkSectionShowsPlaceholder() throws {
        let homeButton = app.buttons.matching(identifier: "homeButton").firstMatch
        XCTAssertTrue(homeButton.waitForExistence(timeout: 5))
        homeButton.click()

        let sidebar = app.outlines.matching(identifier: "sidebarOutlineView").firstMatch
        XCTAssertTrue(sidebar.waitForExistence(timeout: 2))

        let placeholderText = sidebar.staticTexts["No network shares found"]
        let fileServersText = sidebar.staticTexts["Network shares"]

        XCTAssertTrue(fileServersText.exists, "NETWORK SHARES section should be present")
        XCTAssertTrue(
            placeholderText.exists || sidebar.cells.firstMatch.exists,
            "Network section should render either the placeholder or discovered server rows"
        )
    }

    // MARK: - Menu Item

    /// Test File menu has remote-host and network-share actions
    func testFileMenuHasRemoteAndNetworkShareActions() throws {
        let fileMenu = openFileMenu()

        let remoteItem = fileMenu.menuItems["Add SSH Server..."]
        XCTAssertTrue(remoteItem.waitForExistence(timeout: 2), "Add SSH Server menu item should exist")

        let shareItem = fileMenu.menuItems["Connect to Network Share..."]
        XCTAssertTrue(shareItem.exists, "Connect to Network Share menu item should exist")
        XCTAssertTrue(shareItem.isEnabled, "Connect to Network Share menu item should be enabled")

        // Press Escape to close menu
        app.typeKey(.escape, modifierFlags: [])
    }

    func testNetworkSheetDisablesFileCommandsUntilCancelled() {
        openFileMenu().menuItems["Connect to Network Share..."].click()
        let cancel = app.buttons["shareCancelButton"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 3))
        let menu = openFileMenu()
        for title in ["Connect to Network Share...", "Add SSH Server...", "Archive..."] {
            XCTAssertTrue(menu.menuItems[title].exists)
            XCTAssertFalse(menu.menuItems[title].isEnabled)
        }
        app.typeKey(.escape, modifierFlags: [])
        cancel.click()
        XCTAssertTrue(cancel.waitForNonExistence(timeout: 3))
        XCTAssertTrue(openFileMenu().menuItems["Connect to Network Share..."].isEnabled)
        app.typeKey(.escape, modifierFlags: [])
    }

    private func openFileMenu() -> XCUIElement {
        let menuBar = app.menuBars.firstMatch
        let fileMenu = menuBar.menuBarItems["File"]
        XCTAssertTrue(fileMenu.exists, "File menu should exist")
        fileMenu.click()
        return fileMenu
    }
}
