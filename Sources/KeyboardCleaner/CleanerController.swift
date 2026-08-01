import AppKit
import ApplicationServices
import Foundation

@MainActor
final class CleanerController: ObservableObject {
    enum Phase: Equatable {
        case ready
        case countdown(Int)
        case locked
    }

    static let shared = CleanerController()

    @Published private(set) var phase: Phase = .ready
    @Published private(set) var accessibilityGranted = AXIsProcessTrusted()
    @Published var showPermissionHelp = false
    @Published var errorMessage: String?

    var isLocked: Bool { phase == .locked }

    private let interceptor = KeyboardInterceptor()
    private var countdownTask: Task<Void, Never>?

    private init() { }

    func lockButtonPressed() {
        refreshPermission()

        guard accessibilityGranted else {
            requestAccessibilityPermission()
            showPermissionHelp = true
            return
        }

        startCountdown()
    }

    func refreshPermission() {
        accessibilityGranted = AXIsProcessTrusted()
        if accessibilityGranted {
            showPermissionHelp = false
            errorMessage = nil
        }
    }

    func requestAccessibilityPermission() {
        let promptKey = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        let options = [promptKey: true] as CFDictionary
        accessibilityGranted = AXIsProcessTrustedWithOptions(options)
    }

    func openAccessibilitySettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") else {
            return
        }
        NSWorkspace.shared.open(url)
    }

    func startCountdown() {
        guard phase == .ready else { return }
        errorMessage = nil
        countdownTask?.cancel()

        countdownTask = Task { [weak self] in
            for value in stride(from: 3, through: 1, by: -1) {
                guard !Task.isCancelled else { return }
                self?.phase = .countdown(value)
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }

            guard !Task.isCancelled else { return }
            self?.engageLock()
        }
    }

    func cancelCountdown() {
        countdownTask?.cancel()
        countdownTask = nil
        phase = .ready
    }

    func unlock() {
        countdownTask?.cancel()
        countdownTask = nil
        interceptor.stop()
        CleaningOverlayController.shared.hide()
        phase = .ready
        NSApp.activate(ignoringOtherApps: true)
    }

    private func engageLock() {
        do {
            try interceptor.start { [weak self] in
                self?.unlock()
            }
            phase = .locked
            CleaningOverlayController.shared.show(controller: self)
        } catch {
            interceptor.stop()
            phase = .ready
            refreshPermission()
            errorMessage = "The keyboard lock could not start. Confirm Accessibility access, then try again."
        }
    }
}
