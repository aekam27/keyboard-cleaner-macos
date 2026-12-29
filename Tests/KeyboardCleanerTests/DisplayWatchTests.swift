import AppKit
import XCTest
@testable import KeyboardCleaner

@MainActor
private final class ScreenFixture {
    let center = NotificationCenter()
    var pending: [DisplayWatch.Redraw] = []
    var redraws = 0
    lazy var watch = DisplayWatch(center: center) { [weak self] in self?.pending.append($0) }
    func start() { watch.start { [weak self] in self?.redraws += 1 } }
    func change() { center.post(name: NSApplication.didChangeScreenParametersNotification, object: nil) }
    func drain() { pending.forEach { $0() }; pending.removeAll() }
}

final class DisplayWatchTests: XCTestCase {
    @MainActor func testUnlockInvalidatesAlreadyQueuedWork() async {
        let f = ScreenFixture()
        f.start()
        f.change()
        XCTAssertEqual(f.pending.count, 1)
        f.watch.stop()
        f.change()
        XCTAssertEqual(f.pending.count, 1)
        f.drain()
        XCTAssertEqual(f.redraws, 0)
    }

    @MainActor func testQuickRestartCannotInheritQueuedWork() async {
        let f = ScreenFixture()
        f.start()
        f.change()
        f.watch.stop()
        f.start()
        f.drain()
        XCTAssertEqual(f.redraws, 0)
        f.change()
        f.drain()
        XCTAssertEqual(f.redraws, 1)
    }

    @MainActor func testOnlyOneObserverAfterRepeatedStarts() async {
        let f = ScreenFixture()
        for _ in 0..<10 { f.start() }
        f.change()
        f.drain()
        XCTAssertEqual(f.redraws, 1)
        f.watch.stop()
        f.watch.stop()
        f.change()
        XCTAssertTrue(f.pending.isEmpty)
    }

    @MainActor func testNewDisplayStillRedrawsWithDefaultQueue() async {
        let center = NotificationCenter()
        let watch = DisplayWatch(center: center)
        let signal = expectation(description: "active refresh")
        watch.start { signal.fulfill() }
        center.post(name: NSApplication.didChangeScreenParametersNotification, object: nil)
        await fulfillment(of: [signal], timeout: 2)
        watch.stop()
    }

    @MainActor func testOfflineReplay() async {
        XCTAssertTrue(SessionReplay.run())
    }
}
