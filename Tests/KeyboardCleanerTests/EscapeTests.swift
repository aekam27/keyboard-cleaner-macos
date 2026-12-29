import AppKit
import XCTest
@testable import KeyboardCleaner

final class EscapeTests: XCTestCase {
    @MainActor func testOnlyKeyboardAndMediaEventsAreSelected() async {
        let mask = KeyboardInterceptor.eventMask
        let expected = [CGEventType.keyDown, .keyUp, .flagsChanged]
            .reduce(CGEventMask(1) << 14) { $0 | (CGEventMask(1) << $1.rawValue) }
        XCTAssertEqual(mask, expected)
        for type in [CGEventType.leftMouseDown, .rightMouseUp, .mouseMoved, .scrollWheel] {
            XCTAssertEqual(mask & (CGEventMask(1) << type.rawValue), 0)
        }
    }

    @MainActor func testShortPressAndOrphanedRepeatsCannotUnlock() async throws {
        let hold = EscapeHold()
        var count = 0
        hold.begin(repeated: true) { count += 1 }
        XCTAssertNil(hold.timer)
        hold.begin(repeated: false) { count += 1 }
        let old = try XCTUnwrap(hold.timer)
        XCTAssertEqual(old.fireDate.timeIntervalSinceNow, 3, accuracy: 0.25)
        hold.cancel()
        old.fire()
        XCTAssertFalse(old.isValid)
        XCTAssertEqual(count, 0)
    }

    @MainActor func testContinuousHoldFiresOnceWithoutResetOnRepeat() async throws {
        let hold = EscapeHold()
        var count = 0
        hold.begin(repeated: false) { count += 1 }
        let timer = try XCTUnwrap(hold.timer)
        for _ in 0..<30 { hold.begin(repeated: true) { count += 10 } }
        hold.begin(repeated: false) { count += 10 }
        XCTAssertTrue(hold.timer === timer)
        timer.fire()
        timer.fire()
        XCTAssertEqual(count, 1)
        XCTAssertNil(hold.timer)
    }
}
