import AppKit
import SwiftUI

@MainActor
final class CleaningOverlayController {
    static let shared = CleaningOverlayController()

    private var windows: [NSWindow] = []
    private var screenObserver: NSObjectProtocol?

    private init() { }

    func show(controller: CleanerController) {
        hide()
        windows = NSScreen.screens.map { makeWindow(for: $0, controller: controller) }
        windows.forEach { $0.orderFrontRegardless() }
        NSApp.activate(ignoringOtherApps: true)

        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self, weak controller] _ in
            guard let self, let controller else { return }
            Task { @MainActor in self.show(controller: controller) }
        }
    }

    func hide() {
        if let screenObserver {
            NotificationCenter.default.removeObserver(screenObserver)
            self.screenObserver = nil
        }
        windows.forEach { $0.orderOut(nil) }
        windows.removeAll()
    }

    private func makeWindow(for screen: NSScreen, controller: CleanerController) -> NSWindow {
        let window = NSWindow(
            contentRect: screen.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false,
            screen: screen
        )
        window.level = .screenSaver
        window.backgroundColor = NSColor(red: 0.025, green: 0.035, blue: 0.055, alpha: 1)
        window.isOpaque = true
        window.hasShadow = false
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        window.contentView = NSHostingView(rootView: CleaningOverlayView(controller: controller))
        window.setFrame(screen.frame, display: true)
        return window
    }
}
