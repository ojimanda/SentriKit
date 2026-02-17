import Foundation

public protocol Monitor: AnyObject {
    var onSignal: ((MonitorSignal) -> Void)? { get set }
    func start()
    func stop()
}

public protocol RiskScoring: AnyObject {
    func process(signal: MonitorSignal, currentScore: Int) -> (events: [SecurityEvent], newScore: Int, newLevel: RiskLevel)
}

public protocol Dispatching: AnyObject {
    func dispatch(_ event: SecurityEvent)
}

public protocol SentriKitMonitorDelegate: AnyObject {
    func sentriKitMonitor(_ monitor: SentriKitMonitor, didReceive event: SecurityEvent)
}
