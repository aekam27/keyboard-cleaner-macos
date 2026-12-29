import SwiftUI
import XCTest
@testable import KeyboardCleaner

final class ViewTests: XCTestCase {
    @MainActor func testSessionScreensRenderOffscreen() async throws {
        _ = NSApplication.shared
        let f = Fixture()
        f.allowed = false
        let c = f.controller
        let setup = CGSize(width: 520, height: 660)
        let display = CGSize(width: 1000, height: 700)
        c.lockButtonPressed()
        try render(ContentView(controller: c), size: setup, name: "permission")
        f.allowed = true
        c.refreshPermission()
        try render(ContentView(controller: c), size: setup, name: "ready")
        c.lockButtonPressed()
        f.advance(1)
        try render(ContentView(controller: c), size: setup, name: "countdown")
        f.advance(2)
        f.advance(12)
        try render(ContentView(controller: c), size: setup, name: "locked")
        try render(CleaningOverlayView(controller: c), size: display, name: "cleaning")
        f.advance(43)
        try render(CleaningOverlayView(controller: c), size: display, name: "warning")
        try render(CleaningOverlayView(controller: c), size: CGSize(width: 320, height: 240), name: "small")
        f.advance(5)
        f.engage(.manual)
        try render(CleaningOverlayView(controller: c), size: display, name: "manual")
        c.unlock()
        f.assertReady()
    }

    @MainActor private func render<Content: View>(_ content: Content, size: CGSize, name: String) throws {
        let frame = NSRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: .aqua)
        let view = NSHostingView(rootView: content.frame(width: size.width, height: size.height))
        window.contentView = view
        view.layoutSubtreeIfNeeded()
        XCTAssertEqual(view.bounds.size, size)
        let bitmap = try XCTUnwrap(view.bitmapImageRepForCachingDisplay(in: frame))
        view.cacheDisplay(in: frame, to: bitmap)
        guard let directory = ProcessInfo.processInfo.environment["KEYBOARD_SCREENSHOTS"] else { return }
        let png = try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
        try png.write(to: URL(fileURLWithPath: directory).appendingPathComponent(name + ".png"))
    }
}
