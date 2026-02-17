import Foundation

final class MonitorOrchestrator {
    private let monitors: [Monitor]
    private let riskEngine: RiskScoring
    private let dispatcher: Dispatching
    private let stateStore: StateStore
    private let configurationProvider: () -> MonitorConfiguration
    private let logger: SentriKitLogging

    init(
        monitors: [Monitor],
        riskEngine: RiskScoring,
        dispatcher: Dispatching,
        stateStore: StateStore,
        configurationProvider: @escaping () -> MonitorConfiguration,
        logger: SentriKitLogging
    ) {
        self.monitors = monitors
        self.riskEngine = riskEngine
        self.dispatcher = dispatcher
        self.stateStore = stateStore
        self.configurationProvider = configurationProvider
        self.logger = logger
    }

    func startAll(handleSignal: @escaping (MonitorSignal) -> Void) {
        for monitor in monitors {
            monitor.onSignal = handleSignal
            monitor.start()
        }
        logger.log(.info, message: "Monitors started", metadata: ["count": "\(monitors.count)"])
    }

    func stopAll() {
        for monitor in monitors {
            monitor.stop()
            monitor.onSignal = nil
        }
        logger.log(.info, message: "Monitors stopped", metadata: ["count": "\(monitors.count)"])
    }

    func handle(_ signal: MonitorSignal) {
        let config = configurationProvider()
        let event = map(signal)

        let transition = riskEngine.process(signal: signal, currentScore: stateStore.riskScore)
        stateStore.applyRisk(score: transition.newScore, level: transition.newLevel)

        if event.severity >= config.minimumSeverity {
            stateStore.setLastEvent(event)
            dispatcher.dispatch(event)
        }

        for riskEvent in transition.events where riskEvent.severity >= config.minimumSeverity {
            stateStore.setLastEvent(riskEvent)
            dispatcher.dispatch(riskEvent)
        }

        logger.log(
            .debug,
            message: "Signal processed",
            metadata: [
                "signal": event.type.rawValue,
                "score": "\(transition.newScore)",
                "level": transition.newLevel.rawValue
            ]
        )
    }

    private func map(_ signal: MonitorSignal) -> SecurityEvent {
        let type: EventType
        let severity: Severity
        let action: RecommendedAction

        switch signal.type {
        case .phoneCallStarted:
            type = .phoneCallStarted
            severity = .medium
            action = .showWarning
        case .phoneCallEnded:
            type = .phoneCallEnded
            severity = .low
            action = .logOnly
        case .phoneCallInterrupted:
            type = .phoneCallInterrupted
            severity = .medium
            action = .showWarning
        case .screenCaptureStarted:
            type = .screenCaptureStarted
            severity = .high
            action = .pauseSensitiveFlow
        case .screenCaptureEnded:
            type = .screenCaptureEnded
            severity = .low
            action = .logOnly
        case .networkOffline:
            type = .networkOffline
            severity = .high
            action = .pauseSensitiveFlow
        case .networkOnline:
            type = .networkOnline
            severity = .low
            action = .logOnly
        case .networkUnstable:
            type = .networkUnstable
            severity = .medium
            action = .showWarning
        case .monitorDegraded:
            type = .monitorDegraded
            severity = .medium
            action = .logOnly
        }

        return SecurityEvent(
            timestamp: signal.timestamp,
            type: type,
            severity: severity,
            metadata: signal.metadata,
            recommendedAction: action
        )
    }
}
