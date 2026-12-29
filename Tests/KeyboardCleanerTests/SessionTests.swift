import AppKit
import XCTest
@testable import KeyboardCleaner

@MainActor
final class TestBlocker: KeyboardBlocking {
    var starts = 0
    var stops = 0
    var fail = false
    var available = true
    var isEnabled = false
    var callback: ((StopReason) -> Void)?
    func start(onStop: @escaping (StopReason) -> Void) throws {
        starts += 1
        if fail { throw KeyboardInterceptorError.eventTapUnavailable }
        callback = onStop
        isEnabled = available
    }
    func stop() {
        stops += 1
        isEnabled = false
        callback = nil
    }
}

@MainActor
final class TestSurface: CleaningSurface {
    var connected = true
    var visible = false
    var shows = 0
    func show(controller: CleanerController) -> Bool {
        shows += 1
        visible = connected
        return visible
    }
    func hide() { visible = false }
}

@MainActor
final class Fixture {
    let keys = TestBlocker()
    let surface = TestSurface()
    var allowed = true
    var requests = 0
    var now = 0.0
    lazy var controller = CleanerController(
        interceptor: keys, overlay: surface, hasAccess: { [unowned self] in self.allowed },
        requestAccess: { [unowned self] in self.requests += 1; return self.allowed },
        now: { [unowned self] in self.now }, automaticUpdates: false
    )
    func advance(_ seconds: Double) {
        now += seconds
        controller.tick()
    }
    func engage(_ length: CleaningLength = .minute) {
        controller.selectLength(length)
        controller.lockButtonPressed()
        advance(3)
    }
    func assertReady(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(controller.phase, .ready, file: file, line: line)
        XCTAssertNil(controller.remainingSeconds, file: file, line: line)
        XCTAssertFalse(surface.visible, file: file, line: line)
        XCTAssertFalse(keys.isEnabled, file: file, line: line)
    }
}

final class SessionTests: XCTestCase {
    @MainActor func testCountdownDoesNotConsumeSessionTime() async {
        let f = Fixture()
        let c = f.controller
        XCTAssertEqual(c.length, .minute)
        c.lockButtonPressed()
        XCTAssertEqual(c.phase, .countdown(3))
        f.advance(1)
        XCTAssertEqual(c.phase, .countdown(2))
        f.advance(1.99)
        XCTAssertEqual(c.phase, .countdown(1))
        XCTAssertEqual(f.keys.starts, 0)
        f.advance(0.02)
        XCTAssertTrue(c.isLocked)
        XCTAssertTrue(f.surface.visible)
        XCTAssertTrue(f.keys.isEnabled)
        XCTAssertEqual(c.timeLabel, "1:00")
    }

    @MainActor func testAllTimedPresetsReleaseOnDeadline() async {
        for length in [CleaningLength.quick, .minute, .twoMinutes, .fiveMinutes] {
            let f = Fixture()
            f.engage(length)
            XCTAssertEqual(f.controller.remainingSeconds, length.rawValue)
            f.advance(Double(length.rawValue) - 5.125)
            XCTAssertFalse(f.controller.expiresSoon)
            f.advance(0.125)
            XCTAssertTrue(f.controller.expiresSoon)
            XCTAssertEqual(f.controller.timeLabel, "0:05")
            f.advance(4.99)
            XCTAssertEqual(f.controller.timeLabel, "0:01")
            XCTAssertTrue(f.keys.isEnabled)
            f.now = 3 + Double(length.rawValue)
            f.controller.tick()
            f.assertReady()
            XCTAssertEqual(f.keys.stops, 1)
        }
    }

    @MainActor func testLateTimerDoesNotExtendPause() async {
        let f = Fixture()
        f.engage(.quick)
        f.advance(38)
        f.assertReady()
    }

    @MainActor func testDelayedCountdownCannotLockMuchLater() async {
        let f = Fixture()
        f.controller.lockButtonPressed()
        f.advance(40)
        f.assertReady()
        XCTAssertEqual(f.keys.starts, 0)
    }

    @MainActor func testManualLastsUntilExplicitRelease() async {
        let f = Fixture()
        f.engage(.manual)
        f.advance(600)
        XCTAssertTrue(f.controller.isLocked)
        XCTAssertEqual(f.controller.timeLabel, "Manual unlock")
        XCTAssertFalse(f.controller.expiresSoon)
        f.controller.unlock()
        f.assertReady()
    }

    @MainActor func testCancelThenRestartDoesNotInheritCountdown() async {
        let f = Fixture()
        f.controller.lockButtonPressed()
        f.advance(2)
        f.controller.cancelCountdown()
        f.advance(100)
        f.assertReady()
        XCTAssertEqual(f.keys.starts, 0)
        f.engage()
        XCTAssertTrue(f.controller.isLocked)
        XCTAssertEqual(f.keys.starts, 1)
    }

    @MainActor func testDuplicateStartAndLateCancelCannotChangeAnActivePause() async {
        let f = Fixture()
        f.controller.lockButtonPressed()
        f.advance(2)
        f.controller.lockButtonPressed()
        f.controller.selectLength(.manual)
        f.advance(1)
        f.controller.cancelCountdown()
        f.controller.lockButtonPressed()
        XCTAssertTrue(f.controller.isLocked)
        XCTAssertEqual(f.controller.remainingSeconds, 60)
        XCTAssertEqual(f.keys.starts, 1)
        XCTAssertEqual(f.surface.shows, 1)
    }

    @MainActor func testUnlockIsIdempotentAndOldDeadlineCannotEndNextSession() async {
        let f = Fixture()
        f.engage(.quick)
        f.advance(28)
        f.controller.unlock()
        f.controller.unlock()
        XCTAssertEqual(f.keys.stops, 1)
        f.engage()
        f.advance(1)
        XCTAssertTrue(f.keys.isEnabled)
        XCTAssertEqual(f.controller.remainingSeconds, 59)
    }

    @MainActor func testPermissionRequestNeverStartsCleaning() async {
        let f = Fixture()
        f.allowed = false
        f.controller.lockButtonPressed()
        XCTAssertEqual(f.requests, 1)
        XCTAssertTrue(f.controller.showPermissionHelp)
        f.allowed = true
        f.controller.refreshPermission()
        f.advance(4)
        f.assertReady()
        XCTAssertFalse(f.controller.showPermissionHelp)
        XCTAssertEqual(f.keys.starts, 0)
    }

    @MainActor func testRevocationDuringCountdownPreventsStart() async {
        let f = Fixture()
        f.controller.lockButtonPressed()
        f.allowed = false
        f.advance(3)
        f.assertReady()
        XCTAssertEqual(f.keys.starts, 0)
        XCTAssertTrue(f.controller.showPermissionHelp)
    }

    @MainActor func testRevocationDuringCleaningRestoresTyping() async {
        let f = Fixture()
        f.engage(.manual)
        f.allowed = false
        f.advance(1)
        f.assertReady()
        XCTAssertTrue(f.controller.showPermissionHelp)
    }

    @MainActor func testUnavailableTapNeverShowsAnOverlay() async {
        for throwsError in [true, false] {
            let f = Fixture()
            f.keys.fail = throwsError
            f.keys.available = false
            f.engage()
            f.assertReady()
            XCTAssertEqual(f.surface.shows, 0)
            XCTAssertNotNil(f.controller.errorMessage)
            XCTAssertEqual(f.keys.stops, 1)
        }
    }

    @MainActor func testLostInputTapRestoresTyping() async {
        let f = Fixture()
        f.engage()
        f.keys.isEnabled = false
        f.advance(0.1)
        f.assertReady()
        XCTAssertNotNil(f.controller.errorMessage)
    }

    @MainActor func testNoDisplayOrLastDisplayRemovedEndsCleaning() async {
        let f = Fixture()
        f.surface.connected = false
        f.engage()
        f.assertReady()
        f.surface.connected = true
        f.engage()
        XCTAssertTrue(f.keys.isEnabled)
        f.controller.displayLost()
        f.assertReady()
        XCTAssertEqual(f.keys.stops, 2)
    }

    @MainActor func testEscapeAndInterruptionEndOnlyTheirOwnSession() async throws {
        for reason in [StopReason.escape, .interrupted] {
            let f = Fixture()
            f.engage()
            let earlier = try XCTUnwrap(f.keys.callback)
            earlier(reason)
            f.assertReady()
            f.engage()
            earlier(reason)
            XCTAssertTrue(f.keys.isEnabled)
            XCTAssertTrue(f.surface.visible)
            f.keys.callback?(reason)
            f.assertReady()
        }
    }

    @MainActor func testSuspendDuringCountdownOrPauseCannotResumeAutomatically() async {
        for second in [1.0, 3.0] {
            let f = Fixture()
            f.controller.lockButtonPressed()
            f.advance(second)
            f.controller.unlock()
            f.advance(120)
            f.assertReady()
        }
    }

    @MainActor func testRealRunLoopCancelsBeforeItEverStartsBlocking() async throws {
        let keys = TestBlocker()
        let c = CleanerController(interceptor: keys, overlay: TestSurface(), hasAccess: { true })
        c.lockButtonPressed()
        c.cancelCountdown()
        try await Task.sleep(nanoseconds: 150_000_000)
        XCTAssertEqual(keys.starts, 0)
        XCTAssertEqual(c.phase, .ready)
    }
}

extension SessionTests {
    @MainActor func testRunLoopDrivesBothDeadlines() async throws {
        let f = Fixture()
        let c = CleanerController(interceptor: f.keys, overlay: f.surface, hasAccess: { true },
                                  now: { f.now })
        defer { c.unlock() }
        c.selectLength(.quick)
        c.lockButtonPressed()
        f.now = 3
        for _ in 0..<80 where !c.isLocked {
            try await Task.sleep(nanoseconds: 25_000_000)
        }
        XCTAssertTrue(f.surface.visible)
        XCTAssertTrue(f.keys.isEnabled)
        f.now = 33
        for _ in 0..<80 where c.isLocked {
            try await Task.sleep(nanoseconds: 25_000_000)
        }
        XCTAssertEqual(c.phase, .ready)
        XCTAssertFalse(f.surface.visible)
        XCTAssertFalse(f.keys.isEnabled)
    }
}
