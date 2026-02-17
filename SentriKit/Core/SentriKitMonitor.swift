import Dispatch
import Foundation
#if canImport(Combine)
import Combine
#endif

public final class SentriKitMonitor {
    public static let shared = SentriKitMonitor()

    public weak var delegate: SentriKitMonitorDelegate?
    public var onEvent: ((SecurityEvent) -> Void)?

#if canImport(Combine)
    let eventSubject = PassthroughSubject<SecurityEvent, Never>()
    public var publisher: AnyPublisher<SecurityEvent, Never> { eventSubject.eraseToAnyPublisher() }
#endif

    private let queue = DispatchQueue(label: "monitor.queue")
    private let stateStore = StateStore()
    private lazy var dispatcher = EventDispatcher(monitor: self, queueProvider: { [weak self] in
        self?.configuration.callbackQueue ?? .main
    })
    private var configuration = MonitorConfiguration()
    private var orchestrator: MonitorOrchestrator?

    private let phoneCallMonitor: Monitor
    private let screenCaptureMonitor: Monitor
    private let networkMonitor: Monitor

    public convenience init() {
        self.init(
            phoneCallMonitor: PhoneCallMonitor(),
            screenCaptureMonitor: ScreenCaptureMonitor(),
            networkMonitor: NetworkMonitor()
        )
    }

    init(phoneCallMonitor: Monitor, screenCaptureMonitor: Monitor, networkMonitor: Monitor) {
        self.phoneCallMonitor = phoneCallMonitor
        self.screenCaptureMonitor = screenCaptureMonitor
        self.networkMonitor = networkMonitor
    }

    public func start(configuration: MonitorConfiguration = .init()) {
        queue.async {
            if self.stateStore.isRunning {
                self.orchestrator?.stopAll()
                self.orchestrator = nil
                self.stateStore.didStop()
                self.configuration.logger.log(.info, message: "Monitor reconfigured while running", metadata: [:])
            }

            self.configuration = configuration
            (self.networkMonitor as? NetworkMonitor)?.configure(minimumEmitInterval: configuration.networkProbeInterval)
            let monitors = self.enabledMonitors(for: configuration)
            let riskEngine = DefaultRiskEngine(weightsOverride: configuration.riskWeightsOverride)

            self.orchestrator = MonitorOrchestrator(
                monitors: monitors,
                riskEngine: riskEngine,
                dispatcher: self.dispatcher,
                stateStore: self.stateStore,
                configurationProvider: { [weak self] in self?.configuration ?? configuration },
                logger: configuration.logger
            )

            self.stateStore.didStart()
            configuration.logger.log(.info, message: "SentriKit monitor started", metadata: [:])
            self.orchestrator?.startAll { [weak self] signal in
                self?.queue.async {
                    guard let self, self.stateStore.isRunning else { return }
                    self.orchestrator?.handle(signal)
                }
            }
        }
    }

    public func stop() {
        queue.async {
            guard self.stateStore.isRunning else { return }
            self.orchestrator?.stopAll()
            self.orchestrator = nil
            self.stateStore.didStop()
            self.configuration.logger.log(.info, message: "SentriKit monitor stopped", metadata: [:])
        }
    }

    public func currentSnapshot() -> MonitorSnapshot {
        queue.sync {
            stateStore.snapshot()
        }
    }

    private func enabledMonitors(for configuration: MonitorConfiguration) -> [Monitor] {
        var monitors = [Monitor]()
        if configuration.enablePhoneCallMonitor { monitors.append(phoneCallMonitor) }
        if configuration.enableScreenCaptureMonitor { monitors.append(screenCaptureMonitor) }
        if configuration.enableNetworkMonitor { monitors.append(networkMonitor) }
        return monitors
    }
}
