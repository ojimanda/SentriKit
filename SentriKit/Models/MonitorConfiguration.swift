import Dispatch
import Foundation

public struct MonitorConfiguration: Sendable {
    public var enablePhoneCallMonitor: Bool
    public var enableScreenCaptureMonitor: Bool
    public var enableNetworkMonitor: Bool
    public var networkProbeInterval: TimeInterval
    public var minimumSeverity: Severity
    public var callbackQueue: DispatchQueue
    public var riskWeightsOverride: [EventType: Int]
    public var logger: SentriKitLogging

    public init(
        enablePhoneCallMonitor: Bool = true,
        enableScreenCaptureMonitor: Bool = true,
        enableNetworkMonitor: Bool = true,
        networkProbeInterval: TimeInterval = 5,
        minimumSeverity: Severity = .low,
        callbackQueue: DispatchQueue = .main,
        riskWeightsOverride: [EventType: Int] = [:],
        logger: SentriKitLogging = NoOpLogger()
    ) {
        self.enablePhoneCallMonitor = enablePhoneCallMonitor
        self.enableScreenCaptureMonitor = enableScreenCaptureMonitor
        self.enableNetworkMonitor = enableNetworkMonitor
        self.networkProbeInterval = networkProbeInterval
        self.minimumSeverity = minimumSeverity
        self.callbackQueue = callbackQueue
        self.riskWeightsOverride = riskWeightsOverride
        self.logger = logger
    }
}
