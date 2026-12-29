import AppKit

/// Exercise the real display observer with a private notification center,
/// a queue we can drain by hand, and a counter in place of screen windows.
@MainActor
struct SessionReplay {
    static func run() -> Bool {
        let center = NotificationCenter()
        var pending: [DisplayWatch.Redraw] = []
        let watch = DisplayWatch(center: center) { pending.append($0) }
        var redraws = 0
        func changeDisplay() {
            center.post(name: NSApplication.didChangeScreenParametersNotification, object: nil)
        }
        func drain() {
            let callbacks = pending
            pending.removeAll()
            callbacks.forEach { $0() }
        }

        watch.start { redraws += 1 }
        changeDisplay()
        let scheduled = pending.count
        watch.stop()
        drain()
        let afterUnlock = redraws

        watch.start { redraws += 1 }
        changeDisplay()
        drain()
        watch.stop()
        let passed = scheduled == 1 && afterUnlock == 0 && redraws == 1
        print("""
        Keyboard Cleaner · offline display replay
        Display updates queued before unlock: \(scheduled)
        Redraws after unlock: \(afterUnlock)
        Redraws during a new active session: \(redraws - afterUnlock)
        \(passed ? "PASS" : "FAIL") · No windows, keyboard interception or permission request
        """)
        return passed
    }
}
