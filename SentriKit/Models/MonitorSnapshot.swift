import Foundation

public enum RiskLevel: String, Sendable {
    case low
    case medium
    case high
}

public struct MonitorSnapshot: Sendable {
    public let isRunning: Bool
    public let riskScore: Int
    public let riskLevel: RiskLevel
    public let lastEvent: SecurityEvent?

    public init(isRunning: Bool, riskScore: Int, riskLevel: RiskLevel, lastEvent: SecurityEvent?) {
        self.isRunning = isRunning
        self.riskScore = riskScore
        self.riskLevel = riskLevel
        self.lastEvent = lastEvent
    }
}
