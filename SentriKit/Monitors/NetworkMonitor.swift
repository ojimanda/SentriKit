import Foundation
#if canImport(Network)
import Network
#endif

public final class NetworkMonitor: Monitor {
    public var onSignal: ((MonitorSignal) -> Void)?

    private let queue = DispatchQueue(label: "monitor.network.queue")
    private var started = false
    private var minimumEmitInterval: TimeInterval = 0
    private var lastEmitAt: Date?

#if canImport(Network)
    private var pathMonitor: NWPathMonitor?
    private var lastState: State?
#endif

    public init() {}

    func configure(minimumEmitInterval: TimeInterval) {
        queue.async {
            self.minimumEmitInterval = max(0, minimumEmitInterval)
        }
    }

    public func start() {
        queue.async {
            guard !self.started else { return }
            self.started = true

#if canImport(Network)
            let monitor = NWPathMonitor()
            monitor.pathUpdateHandler = { [weak self] path in
                self?.handle(path: path)
            }
            self.pathMonitor = monitor
            monitor.start(queue: self.queue)
#endif
#if !canImport(Network)
            self.onSignal?(MonitorSignal(type: .monitorDegraded(reason: "network_not_supported"), metadata: ["monitor": "network"]))
#endif
        }
    }

    public func stop() {
        queue.async {
            guard self.started else { return }
            self.started = false

#if canImport(Network)
            self.pathMonitor?.cancel()
            self.pathMonitor = nil
            self.lastState = nil
            self.lastEmitAt = nil
#endif
        }
    }

#if canImport(Network)
    private enum State {
        case online
        case offline
        case unstable
    }

    private func handle(path: NWPath) {
        let nextState: State
        if path.status != .satisfied {
            nextState = .offline
        } else if path.isExpensive || path.isConstrained {
            nextState = .unstable
        } else {
            nextState = .online
        }

        guard nextState != lastState else { return }

        let now = Date()
        if let lastEmitAt, now.timeIntervalSince(lastEmitAt) < minimumEmitInterval {
            return
        }

        lastState = nextState
        lastEmitAt = now

        let interfaceSummary = path.availableInterfaces.map { String(describing: $0.type) }.joined(separator: ",")
        let metadata = ["interfaces": interfaceSummary]

        switch nextState {
        case .online:
            onSignal?(MonitorSignal(type: .networkOnline, metadata: metadata))
        case .offline:
            onSignal?(MonitorSignal(type: .networkOffline, metadata: metadata))
        case .unstable:
            onSignal?(MonitorSignal(type: .networkUnstable, metadata: metadata))
        }
    }
#endif
}
