import AppKit
import ApplicationServices
import Foundation

enum CleaningLength: Int, CaseIterable, Identifiable {
    case quick = 30, minute = 60, twoMinutes = 120, fiveMinutes = 300, manual = 0
    var id: Int { rawValue }
    var label: String {
        switch self {
        case .quick: return "30 sec"
        case .minute: return "1 min"
        case .twoMinutes: return "2 min"
        case .fiveMinutes: return "5 min"
        case .manual: return "Manual"
        }
    }
}

enum StopReason { case escape, interrupted }

@MainActor
protocol KeyboardBlocking: AnyObject {
    var isEnabled: Bool { get }
    func start(onStop: @escaping (StopReason) -> Void) throws
    func stop()
}

@MainActor
protocol CleaningSurface: AnyObject {
    func show(controller: CleanerController) -> Bool
    func hide()
}

@MainActor
final class CleanerController: ObservableObject {
    enum Phase: Equatable {
        case ready
        case countdown(Int)
        case locked
    }

    static let shared = CleanerController(interceptor: KeyboardInterceptor(),
                                          overlay: CleaningOverlayController())

    @Published private(set) var phase: Phase = .ready
    @Published private(set) var accessibilityGranted: Bool
    @Published private(set) var showPermissionHelp = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var length: CleaningLength = .minute
    @Published private(set) var remainingSeconds: Int?

    var isLocked: Bool { phase == .locked }
    var expiresSoon: Bool { remainingSeconds.map { $0 <= 5 } ?? false }
    var timeLabel: String {
        guard let value = remainingSeconds else { return "Manual unlock" }
        return String(format: "%d:%02d", value / 60, value % 60)
    }

    private let interceptor: any KeyboardBlocking
    private let overlay: any CleaningSurface
    private let hasAccess: () -> Bool
    private let requestAccess: () -> Bool
    private let now: () -> TimeInterval
    private let automaticUpdates: Bool
    private var timer: Timer?
    private var deadline: TimeInterval?
    private var session: UUID?
    private var nextPermissionCheck: TimeInterval = 0

    init(interceptor: any KeyboardBlocking, overlay: any CleaningSurface,
         hasAccess: @escaping () -> Bool = { AXIsProcessTrusted() },
         requestAccess: @escaping () -> Bool = {
             let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
             return AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
         },
         now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
         automaticUpdates: Bool = true) {
        self.interceptor = interceptor
        self.overlay = overlay
        self.hasAccess = hasAccess
        self.requestAccess = requestAccess
        self.now = now
        self.automaticUpdates = automaticUpdates
        accessibilityGranted = hasAccess()
    }

    deinit { timer?.invalidate() }

    func selectLength(_ choice: CleaningLength) {
        guard phase == .ready else { return }
        length = choice
    }

    func lockButtonPressed() {
        guard phase == .ready else { return }
        errorMessage = nil
        refreshPermission()
        guard accessibilityGranted else {
            accessibilityGranted = requestAccess()
            showPermissionHelp = !accessibilityGranted
            return
        }

        let id = UUID()
        session = id
        deadline = now() + 3
        phase = .countdown(3)
        guard automaticUpdates else { return }
        let pulse = Timer(timeInterval: 0.1, repeats: true) { [weak self] timer in
            MainActor.assumeIsolated {
                guard let self, self.session == id else { timer.invalidate(); return }
                self.tick()
            }
        }
        timer = pulse
        RunLoop.main.add(pulse, forMode: .common)
    }

    func refreshPermission() {
        accessibilityGranted = hasAccess()
        if accessibilityGranted { showPermissionHelp = false }
    }

    func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    func cancelCountdown() {
        guard case .countdown = phase else { return }
        unlock()
    }

    func unlock() {
        guard session != nil else { return }
        session = nil
        timer?.invalidate()
        timer = nil
        deadline = nil
        if isLocked {
            interceptor.stop()
            overlay.hide()
        }
        remainingSeconds = nil
        phase = .ready
    }

    func displayLost() {
        guard isLocked else { return }
        unlock()
        errorMessage = "Cleaning ended because no display was available."
    }

    private func accessLost() {
        unlock()
        showPermissionHelp = true
        errorMessage = "Allow Accessibility access before starting a new session."
    }

    private func interrupted() {
        unlock()
        errorMessage = "Cleaning stopped because macOS interrupted keyboard blocking."
    }

    // Recompute from elapsed time. A late timer callback must not add cleaning time.
    func tick() {
        guard let session else { return }
        let instant = now()
        switch phase {
        case .ready:
            return
        case .countdown(let previous):
            guard let deadline else { return }
            let left = deadline - instant
            if left > 0 {
                let value = Int(ceil(left))
                if value != previous { phase = .countdown(value) }
                return
            }
            // Never start a surprise lock after a long stall.
            guard left > -1 else { cancelCountdown(); return }
            refreshPermission()
            guard accessibilityGranted else { accessLost(); return }
            engageLock(session)
        case .locked:
            if let deadline {
                let left = deadline - instant
                guard left > 0 else { unlock(); return }
                let value = Int(ceil(left))
                if remainingSeconds != value { remainingSeconds = value }
            }
            guard interceptor.isEnabled else { interrupted(); return }
            if instant >= nextPermissionCheck {
                nextPermissionCheck = instant + 1
                refreshPermission()
                if !accessibilityGranted { accessLost() }
            }
        }
    }

    private func engageLock(_ id: UUID) {
        do {
            try interceptor.start { [weak self] reason in
                guard let self, self.session == id else { return }
                switch reason {
                case .escape: self.unlock()
                case .interrupted: self.interrupted()
                }
            }
        } catch {
            interceptor.stop()
            unlock()
            refreshPermission()
            errorMessage = "The keyboard lock could not start. Check Accessibility access and try again."
            return
        }
        guard session == id, interceptor.isEnabled else {
            interceptor.stop()
            interrupted()
            return
        }
        let started = now()
        nextPermissionCheck = started + 1
        remainingSeconds = length == .manual ? nil : length.rawValue
        deadline = remainingSeconds.map { started + Double($0) }
        phase = .locked
        if !overlay.show(controller: self) { displayLost() }
    }
}
