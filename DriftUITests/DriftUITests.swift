import XCTest

final class DriftUITests: XCTestCase {
  @MainActor func testListening() {
    let app = XCUIApplication()
    continueAfterFailure = false
    app.launch()
    XCTAssertTrue(app.buttons["Play"].waitForExistence(timeout: 8))
    app.buttons["Mixer"].tap()
    app.buttons["White"].tap()
    app.buttons["Done"].tap()
    app.buttons["Next sound"].tap()
    XCTAssertTrue(app.staticTexts["Pink Noise"].exists)
    app.buttons["Previous sound"].tap()
    if app.buttons["Remove from saved"].exists { app.buttons["Remove from saved"].tap() }
    app.buttons["Save sound"].tap()
    app.buttons["Saved"].tap()
    app.buttons["White Noise"].tap()
    app.buttons["Remove from saved"].tap()
    app.sliders["Playback volume"].adjust(toNormalizedSliderPosition: 0.08)
    app.buttons["Play"].tap()
    XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 3))
    app.buttons["Timer"].tap()
    app.buttons["15m"].tap()
    app.buttons["Set timer"].tap()
    XCTAssertTrue(app.buttons["15:00"].exists || app.buttons["14:59"].exists)
    app.buttons["Pause"].tap()
    app.buttons["Mixer"].tap()
    app.sliders["Rain level"].adjust(toNormalizedSliderPosition: 0.5)
    app.buttons["Done"].tap()
    XCTAssertTrue(app.staticTexts["Custom Mix"].exists)
    app.terminate()
    app.launch()
    XCTAssertTrue(app.staticTexts["Custom Mix"].waitForExistence(timeout: 5))
    app.buttons["Next sound"].tap()
    app.sliders["Playback volume"].adjust(toNormalizedSliderPosition: 0.5)
  }
}
