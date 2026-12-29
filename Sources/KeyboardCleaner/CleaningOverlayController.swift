import AppKit
import SwiftUI

@MainActor
final class CleaningOverlayController: CleaningSurface {
    private let watch = DisplayWatch()
    private var windows: [NSWindow] = []

    func show(controller: CleanerController) -> Bool {
        hide()
        guard rebuild(controller: controller) else { return false }
        NSApp.activate(ignoringOtherApps: true)
        watch.start { [weak self, weak controller] in
            guard let self, let controller, controller.isLocked else { return }
            if !self.rebuild(controller: controller) { controller.displayLost() }
        }
        return true
    }

    private func rebuild(controller: CleanerController) -> Bool {
        let replacements = NSScreen.screens.map { makeWindow(for: $0, controller: controller) }
        guard !replacements.isEmpty else { return false }
        replacements.forEach { $0.orderFrontRegardless() }
        windows.forEach { $0.orderOut(nil) }
        windows = replacements
        return true
    }

    func hide() {
        watch.stop()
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
