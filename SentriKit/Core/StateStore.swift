import Foundation

final class StateStore {
    private(set) var isRunning = false
    private(set) var riskScore = 0
    private(set) var riskLevel: RiskLevel = .low
    private(set) var lastEvent: SecurityEvent?

    func didStart() {
        isRunning = true
    }

    func didStop() {
        isRunning = false
        riskScore = 0
        riskLevel = .low
        lastEvent = nil
    }

    func applyRisk(score: Int, level: RiskLevel) {
        riskScore = score
        riskLevel = level
    }

    func setLastEvent(_ event: SecurityEvent) {
        lastEvent = event
    }

    func snapshot() -> MonitorSnapshot {
        MonitorSnapshot(isRunning: isRunning, riskScore: riskScore, riskLevel: riskLevel, lastEvent: lastEvent)
    }
}
