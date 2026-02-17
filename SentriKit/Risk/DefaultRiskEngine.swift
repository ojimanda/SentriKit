import Foundation

public final class DefaultRiskEngine: RiskScoring {
    private let weights: [EventType: Int]

    public init(weightsOverride: [EventType: Int] = [:]) {
        var defaults: [EventType: Int] = [
            .screenCaptureStarted: 60,
            .phoneCallStarted: 30,
            .networkOffline: 40,
            .networkUnstable: 20,
            .screenCaptureEnded: -60,
            .phoneCallEnded: -30,
            .networkOnline: -40
        ]

        for (key, value) in weightsOverride {
            defaults[key] = value
        }

        self.weights = defaults
    }

    public func process(signal: MonitorSignal, currentScore: Int) -> (events: [SecurityEvent], newScore: Int, newLevel: RiskLevel) {
        let type = map(signal.type)
        let delta = weights[type] ?? 0
        let nextScore = max(0, currentScore + delta)
        let oldLevel = Self.level(for: currentScore)
        let nextLevel = Self.level(for: nextScore)

        guard oldLevel != nextLevel else {
            return ([], nextScore, nextLevel)
        }

        let transitionType: EventType = Self.rank(nextLevel) > Self.rank(oldLevel) ? .riskElevated : .riskRecovered
        let event = SecurityEvent(
            timestamp: signal.timestamp,
            type: transitionType,
            severity: severity(for: nextLevel),
            metadata: ["from": oldLevel.rawValue, "to": nextLevel.rawValue],
            recommendedAction: nextLevel == .high ? .pauseSensitiveFlow : .showWarning
        )

        return ([event], nextScore, nextLevel)
    }

    public static func level(for score: Int) -> RiskLevel {
        switch score {
        case 70...:
            return .high
        case 30...:
            return .medium
        default:
            return .low
        }
    }

    private static func rank(_ level: RiskLevel) -> Int {
        switch level {
        case .low:
            return 0
        case .medium:
            return 1
        case .high:
            return 2
        }
    }

    private func severity(for level: RiskLevel) -> Severity {
        switch level {
        case .low:
            return .low
        case .medium:
            return .medium
        case .high:
            return .high
        }
    }

    private func map(_ signalType: MonitorSignalType) -> EventType {
        switch signalType {
        case .phoneCallStarted: return .phoneCallStarted
        case .phoneCallEnded: return .phoneCallEnded
        case .phoneCallInterrupted: return .phoneCallInterrupted
        case .screenCaptureStarted: return .screenCaptureStarted
        case .screenCaptureEnded: return .screenCaptureEnded
        case .networkOffline: return .networkOffline
        case .networkOnline: return .networkOnline
        case .networkUnstable: return .networkUnstable
        case .monitorDegraded: return .monitorDegraded
        }
    }
}
