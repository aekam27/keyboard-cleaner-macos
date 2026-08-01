import ApplicationServices
import Foundation

enum KeyboardInterceptorError: Error {
    case eventTapUnavailable
}

final class KeyboardInterceptor {
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var escapeHoldTimer: Timer?
    private var emergencyUnlock: (() -> Void)?

    func start(emergencyUnlock: @escaping () -> Void) throws {
        stop()
        self.emergencyUnlock = emergencyUnlock

        // 14 is NX_SYSDEFINED, which carries media/function-key events.
        let systemDefinedEvent = CGEventType(rawValue: 14)!
        let eventTypes: [CGEventType] = [
            .keyDown,
            .keyUp,
            .flagsChanged,
            systemDefinedEvent
        ]
        let mask = eventTypes.reduce(CGEventMask(0)) { partial, type in
            partial | (CGEventMask(1) << type.rawValue)
        }

        let pointer = Unmanaged.passUnretained(self).toOpaque()
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: keyboardCleanerEventCallback,
            userInfo: pointer
        ) else {
            self.emergencyUnlock = nil
            throw KeyboardInterceptorError.eventTapUnavailable
        }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        eventTap = tap
        runLoopSource = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
    }

    func stop() {
        escapeHoldTimer?.invalidate()
        escapeHoldTimer = nil

        if let eventTap {
            CGEvent.tapEnable(tap: eventTap, enable: false)
            CFMachPortInvalidate(eventTap)
        }
        if let runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        }

        eventTap = nil
        runLoopSource = nil
        emergencyUnlock = nil
    }

    fileprivate func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let eventTap {
                CGEvent.tapEnable(tap: eventTap, enable: true)
            }
            return nil
        }

        let escapeKeyCode: Int64 = 53
        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)

        if type == .keyDown && keyCode == escapeKeyCode {
            let isRepeat = event.getIntegerValueField(.keyboardEventAutorepeat) != 0
            if !isRepeat && escapeHoldTimer == nil {
                escapeHoldTimer = Timer.scheduledTimer(withTimeInterval: 3, repeats: false) { [weak self] _ in
                    self?.escapeHoldTimer = nil
                    self?.emergencyUnlock?()
                }
            }
        } else if type == .keyUp && keyCode == escapeKeyCode {
            escapeHoldTimer?.invalidate()
            escapeHoldTimer = nil
        }

        // Returning nil consumes the event before applications receive it.
        return nil
    }

    deinit {
        stop()
    }
}

private let keyboardCleanerEventCallback: CGEventTapCallBack = { _, type, event, userInfo in
    guard let userInfo else { return Unmanaged.passUnretained(event) }
    let interceptor = Unmanaged<KeyboardInterceptor>.fromOpaque(userInfo).takeUnretainedValue()
    return interceptor.handle(type: type, event: event)
}
