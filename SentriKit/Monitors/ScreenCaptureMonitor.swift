import Foundation
#if canImport(UIKit)
import UIKit
#endif

public final class ScreenCaptureMonitor: Monitor {
    public var onSignal: ((MonitorSignal) -> Void)?

    private let queue = DispatchQueue(label: "monitor.screenCapture.queue")
    private var started = false
    private var lastCapturedState = false
    private var observer: NSObjectProtocol?

    public init() {}

    public func start() {
        queue.async {
            guard !self.started else { return }
            self.started = true

#if canImport(UIKit)
            self.observer = NotificationCenter.default.addObserver(
                forName: UIScreen.capturedDidChangeNotification,
                object: nil,
                queue: nil
            ) { [weak self] _ in
                self?.queue.async {
                    self?.handleStateChange()
                }
            }
            self.lastCapturedState = UIScreen.main.isCaptured
            if self.lastCapturedState {
                self.onSignal?(MonitorSignal(type: .screenCaptureStarted))
            }
#endif
#if !canImport(UIKit)
            self.onSignal?(MonitorSignal(type: .monitorDegraded(reason: "screen_capture_not_supported"), metadata: ["monitor": "screenCapture"]))
#endif
        }
    }

    public func stop() {
        queue.async {
            guard self.started else { return }
            self.started = false
            self.lastCapturedState = false
            if let observer = self.observer {
                NotificationCenter.default.removeObserver(observer)
                self.observer = nil
            }
        }
    }

    private func handleStateChange() {
#if canImport(UIKit)
        let isCaptured = UIScreen.main.isCaptured
        guard isCaptured != lastCapturedState else { return }
        lastCapturedState = isCaptured
        onSignal?(MonitorSignal(type: isCaptured ? .screenCaptureStarted : .screenCaptureEnded))
#endif
    }
}
