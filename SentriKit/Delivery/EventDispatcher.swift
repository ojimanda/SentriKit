import Dispatch
import Foundation
#if canImport(Combine)
import Combine
#endif

public final class EventDispatcher: Dispatching {
    private let queueProvider: () -> DispatchQueue
    private weak var monitor: SentriKitMonitor?

    init(monitor: SentriKitMonitor, queueProvider: @escaping () -> DispatchQueue) {
        self.monitor = monitor
        self.queueProvider = queueProvider
    }

    public func dispatch(_ event: SecurityEvent) {
        guard let monitor else { return }
        let queue = queueProvider()
        queue.async {
            monitor.delegate?.sentriKitMonitor(monitor, didReceive: event)
            monitor.onEvent?(event)
#if canImport(Combine)
            if #available(macOS 10.15, iOS 13.0, *) {
                monitor.eventSubject.send(event)
            }
#endif
        }
    }
}
