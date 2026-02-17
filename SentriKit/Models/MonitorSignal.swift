import Foundation

public enum MonitorSignalType: Sendable {
    case phoneCallStarted
    case phoneCallEnded
    case phoneCallInterrupted
    case screenCaptureStarted
    case screenCaptureEnded
    case networkOffline
    case networkOnline
    case networkUnstable
    case monitorDegraded(reason: String)
}

public struct MonitorSignal: Sendable {
    public let timestamp: Date
    public let type: MonitorSignalType
    public let metadata: [String: String]

    public init(timestamp: Date = Date(), type: MonitorSignalType, metadata: [String: String] = [:]) {
        self.timestamp = timestamp
        self.type = type
        self.metadata = metadata
    }
}
