import AppKit

/// Removing an observer stops new notifications. A previously queued refresh
/// still needs to check whether the same cleaning session owns the screen.
@MainActor
final class DisplayWatch {
    typealias Redraw = @MainActor () -> Void
    typealias Enqueue = (@escaping Redraw) -> Void
    private let center: NotificationCenter
    private let enqueue: Enqueue
    private var observer: NSObjectProtocol?
    private var session: UUID?

    init(center: NotificationCenter = .default,
         enqueue: @escaping Enqueue = { job in Task { @MainActor in job() } }) {
        self.center = center
        self.enqueue = enqueue
    }

    func start(redraw: @escaping Redraw) {
        stop()
        let id = UUID()
        session = id
        observer = center.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
                                      object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.enqueue { [weak self] in
                    guard self?.session == id else { return }
                    redraw()
                }
            }
        }
    }

    func stop() {
        session = nil
        if let observer { center.removeObserver(observer) }
        observer = nil
    }

    deinit {
        if let observer { center.removeObserver(observer) }
    }
}
