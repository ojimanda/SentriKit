import Foundation

public enum Severity: Int, Comparable, Sendable {
    case low = 0
    case medium = 1
    case high = 2

    public static func < (lhs: Severity, rhs: Severity) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

public enum RecommendedAction: String, Sendable {
    case logOnly
    case showWarning
    case pauseSensitiveFlow
}

public enum EventType: String, Sendable {
    case phoneCallStarted
    case phoneCallEnded
    case phoneCallInterrupted
    case screenCaptureStarted
    case screenCaptureEnded
    case networkOffline
    case networkOnline
    case networkUnstable
    case riskElevated
    case riskRecovered
    case monitorDegraded
}

public struct SecurityEvent: Equatable, Sendable {
    public let id: UUID
    public let timestamp: Date
    public let type: EventType
    public let severity: Severity
    public let metadata: [String: String]
    public let recommendedAction: RecommendedAction

    public init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        type: EventType,
        severity: Severity,
        metadata: [String: String] = [:],
        recommendedAction: RecommendedAction = .logOnly
    ) {
        self.id = id
        self.timestamp = timestamp
        self.type = type
        self.severity = severity
        self.metadata = metadata
        self.recommendedAction = recommendedAction
    }
}
