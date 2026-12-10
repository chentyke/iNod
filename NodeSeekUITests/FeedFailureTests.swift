import XCTest

@MainActor
final class FeedFailureTests: XCTestCase {
    func testEnglishWebsiteMessageAndRetry() {
        continueAfterFailure = false
        let message = "The feed is temporarily unavailable."
        let app = ForumFixture.launch(responseSteps: [
            "https://www.nodeseek.com/?sortBy=replyTime": [["error": message]]
        ])
        XCTAssertTrue(app.staticTexts[message].waitForExistence(timeout: 10))
        let screenshot = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        screenshot.name = "Feed error"
        screenshot.lifetime = .keepAlways
        add(screenshot)

        app.buttons["重试"].tap()
        XCTAssertTrue(ForumFixture.postCard(ForumFixture.threadTitle, in: app).waitForExistence(timeout: 10))
    }
}
