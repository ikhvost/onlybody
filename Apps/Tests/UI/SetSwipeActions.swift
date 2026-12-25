import XCTest

/// Uses explicit short and full drags so tests distinguish revealing an action from deleting a row.
@MainActor
struct SetSwipeActions {
    let app: XCUIApplication

    func swipe(_ index: Int, fully: Bool = false) {
        let row = app.otherElements["active.set.\(index).row"]
        XCTAssertTrue(row.waitForExistence(timeout: 3))
        for _ in 0..<6 where !row.isHittable { app.swipeUp() }
        XCTAssertTrue(row.isHittable)
        row.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: row.coordinate(withNormalizedOffset: CGVector(dx: fully ? 0.05 : 0.55, dy: 0.5)))
    }

    func remove(_ index: Int, fully: Bool = false) {
        swipe(index, fully: fully)
        if !fully {
            let delete = app.buttons["active.set.\(index).delete"]
            XCTAssertTrue(delete.waitForExistence(timeout: 3))
            delete.tap()
        }
    }
}
