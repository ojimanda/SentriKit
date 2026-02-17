import Foundation

public enum LogLevel: String, Sendable {
    case error
    case warn
    case info
    case debug
}

public protocol SentriKitLogging: AnyObject, Sendable {
    func log(_ level: LogLevel, message: String, metadata: [String: String])
}

public final class NoOpLogger: SentriKitLogging, @unchecked Sendable {
    public init() {}

    public func log(_ level: LogLevel, message: String, metadata: [String: String] = [:]) {}
}
