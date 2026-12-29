import ApplicationServices
import Foundation

enum KeyboardInterceptorError: Error {
    case eventTapUnavailable
}

@MainActor
final class KeyboardInterceptor: KeyboardBlocking {
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private let escapeHold = EscapeHold()
    private var onStop: ((StopReason) -> Void)?

    var isEnabled: Bool {
        guard let eventTap else { return false }
        return CFMachPortIsValid(eventTap) && CGEvent.tapIsEnabled(tap: eventTap)
    }

    // NX_SYSDEFINED (14) has no named CGEventType case. Set its bit directly.
    static let eventMask = [CGEventType.keyDown, .keyUp, .flagsChanged]
        .reduce(CGEventMask(1) << 14) { $0 | (CGEventMask(1) << $1.rawValue) }

    func start(onStop: @escaping (StopReason) -> Void) throws {
        stop()
        self.onStop = onStop

        let pointer = Unmanaged.passUnretained(self).toOpaque()
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: Self.eventMask,
            callback: keyboardCleanerEventCallback,
            userInfo: pointer
        ) else {
            self.onStop = nil
            throw KeyboardInterceptorError.eventTapUnavailable
        }

        guard let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0) else {
            CFMachPortInvalidate(tap)
            self.onStop = nil
            throw KeyboardInterceptorError.eventTapUnavailable
        }
        eventTap = tap
        runLoopSource = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
    }

    func stop() {
        escapeHold.cancel()

        if let eventTap {
            CGEvent.tapEnable(tap: eventTap, enable: false)
            CFMachPortInvalidate(eventTap)
        }
        if let runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        }

        eventTap = nil
        runLoopSource = nil
        onStop = nil
    }

    fileprivate func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            // Respect a disabled tap. Let the owner remove the cover once this callback returns.
            escapeHold.cancel()
            if let notify = onStop {
                onStop = nil
                DispatchQueue.main.async { notify(.interrupted) }
            }
            return Unmanaged.passUnretained(event)
        }

        if type == .keyDown || type == .keyUp {
            let escapeKeyCode: Int64 = 53
            if event.getIntegerValueField(.keyboardEventKeycode) == escapeKeyCode {
                if type == .keyDown {
                    let repeated = event.getIntegerValueField(.keyboardEventAutorepeat) != 0
                    escapeHold.begin(repeated: repeated) { [weak self] in self?.onStop?(.escape) }
                } else {
                    escapeHold.cancel()
                }
            }
        }

        // Returning nil consumes the event before applications receive it.
        return nil
    }

    deinit { MainActor.assumeIsolated { stop() } }
}

private let keyboardCleanerEventCallback: CGEventTapCallBack = { _, type, event, userInfo in
    guard let userInfo else { return Unmanaged.passUnretained(event) }
    let interceptor = Unmanaged<KeyboardInterceptor>.fromOpaque(userInfo).takeUnretainedValue()
    // The source is registered only on CFRunLoopGetMain().
    return MainActor.assumeIsolated { interceptor.handle(type: type, event: event) }
}


/// Only a continuous press counts. Auto-repeat cannot start or postpone a hold.
final class EscapeHold {
    private(set) var timer: Timer?

    func begin(repeated: Bool, unlock: @escaping () -> Void) {
        guard !repeated, timer == nil else { return }
        let next = Timer(fire: Date().addingTimeInterval(3), interval: 0, repeats: false) { [weak self] fired in
            guard let self, self.timer === fired else { return }
            self.timer = nil
            unlock()
        }
        timer = next
        RunLoop.main.add(next, forMode: .common)
    }

    func cancel() {
        timer?.invalidate()
        timer = nil
    }

    deinit { timer?.invalidate() }
}
