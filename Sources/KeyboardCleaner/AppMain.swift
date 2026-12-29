import AppKit
import SwiftUI

@main
enum KeyboardCleanerMain {
    @MainActor static func main() {
        if CommandLine.arguments.dropFirst().first == "--replay" {
            if !SessionReplay.run() { exit(1) }
            return
        }
        KeyboardCleanerApp.main()
    }
}

struct KeyboardCleanerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Window("Keyboard Cleaner", id: "cleaner") {
            ContentView(controller: .shared)
                .frame(width: 520, height: 660)
        }
        .windowResizability(.contentSize)
        .commands {
            CommandGroup(replacing: .newItem) { }
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.willSleepNotification, NSWorkspace.screensDidSleepNotification,
                     NSWorkspace.sessionDidResignActiveNotification] {
            center.addObserver(self, selector: #selector(suspendCleaning), name: name, object: nil)
        }
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func suspendCleaning(_ notification: Notification) {
        CleanerController.shared.unlock()
    }

    func applicationWillResignActive(_ notification: Notification) {
        CleanerController.shared.cancelCountdown()
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        CleanerController.shared.refreshPermission()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        CleanerController.shared.unlock()
        return .terminateNow
    }

    func applicationWillTerminate(_ notification: Notification) {
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        CleanerController.shared.unlock()
    }
}
