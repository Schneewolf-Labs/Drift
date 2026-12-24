import XCTest

final class DriftUITests: XCTestCase {
  @MainActor func testMixingPreference() {
    let app = XCUIApplication()
    continueAfterFailure = false
    app.launch()
    app.sliders["Playback volume"].adjust(toNormalizedSliderPosition: 0.08)
    app.buttons["Play"].tap()
    app.buttons["Settings"].tap()
    let toggle = app.switches["mixWithOthers"].firstMatch
    let initial = toggle.value as? String
    func flip() { toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap() }
    if initial == "1" { flip() }
    flip()
    XCTAssertEqual(toggle.value as? String, "1")
    app.buttons["Done"].tap()
    XCTAssertTrue(app.buttons["Pause"].exists)
    app.terminate()
    app.launch()
    app.buttons["Settings"].tap()
    XCTAssertEqual(toggle.value as? String, "1")
    app.buttons["Done"].tap()
    app.buttons["Play"].tap()
    XCUIDevice.shared.press(.home)
    XCTAssertTrue(app.wait(for: .runningBackground, timeout: 5))
    app.activate()
    XCTAssertTrue(app.wait(for: .runningForeground, timeout: 5))
    XCTAssertTrue(app.buttons["Settings"].wait(for: \.isHittable, toEqual: true, timeout: 5))
    XCTAssertTrue(app.buttons["Pause"].exists)
    app.buttons["Settings"].tap()
    XCTAssertTrue(toggle.waitForExistence(timeout: 5))
    flip()
    XCTAssertEqual(toggle.value as? String, "0")
    if initial == "1" { flip() }
    app.buttons["Done"].tap()
    app.buttons["Pause"].tap()
    app.sliders["Playback volume"].adjust(toNormalizedSliderPosition: 0.5)
  }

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
