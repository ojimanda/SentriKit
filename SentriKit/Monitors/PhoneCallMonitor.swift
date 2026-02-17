import Foundation
#if canImport(CallKit) && (os(iOS) || targetEnvironment(macCatalyst))
import CallKit
#endif
#if canImport(AVFAudio) && (os(iOS) || targetEnvironment(macCatalyst))
import AVFAudio
#endif

public final class PhoneCallMonitor: NSObject, Monitor {
    public var onSignal: ((MonitorSignal) -> Void)?

    private let queue = DispatchQueue(label: "monitor.phoneCall.queue")
    private var started = false

#if canImport(CallKit) && (os(iOS) || targetEnvironment(macCatalyst))
    private let callObserver = CXCallObserver()
    private var hasActiveCall = false
#endif

#if canImport(AVFAudio) && (os(iOS) || targetEnvironment(macCatalyst))
    private var audioInterruptionObserver: NSObjectProtocol?
#endif

    public override init() {
        super.init()
    }

    public func start() {
        queue.async {
            guard !self.started else { return }
            self.started = true

#if canImport(CallKit) && (os(iOS) || targetEnvironment(macCatalyst))
            self.callObserver.setDelegate(self, queue: self.queue)
#endif

#if canImport(AVFAudio) && (os(iOS) || targetEnvironment(macCatalyst))
            self.audioInterruptionObserver = NotificationCenter.default.addObserver(
                forName: AVAudioSession.interruptionNotification,
                object: nil,
                queue: nil
            ) { [weak self] notification in
                self?.queue.async {
                    self?.handleAudioInterruption(notification)
                }
            }
#endif
#if !(canImport(CallKit) && (os(iOS) || targetEnvironment(macCatalyst)))
            self.emit(.monitorDegraded(reason: "phone_call_not_supported"), metadata: ["monitor": "phoneCall"])
#endif
        }
    }

    public func stop() {
        queue.async {
            guard self.started else { return }
            self.started = false

#if canImport(CallKit) && (os(iOS) || targetEnvironment(macCatalyst))
            self.callObserver.setDelegate(nil, queue: nil)
            self.hasActiveCall = false
#endif

#if canImport(AVFAudio) && (os(iOS) || targetEnvironment(macCatalyst))
            if let observer = self.audioInterruptionObserver {
                NotificationCenter.default.removeObserver(observer)
                self.audioInterruptionObserver = nil
            }
#endif
        }
    }

    private func emit(_ type: MonitorSignalType, metadata: [String: String] = [:]) {
        guard started else { return }
        onSignal?(MonitorSignal(type: type, metadata: metadata))
    }

#if canImport(AVFAudio) && (os(iOS) || targetEnvironment(macCatalyst))
    private func handleAudioInterruption(_ notification: Notification) {
        guard
            let value = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
            let interruptionType = AVAudioSession.InterruptionType(rawValue: value),
            interruptionType == .began
        else {
            return
        }

        emit(.phoneCallInterrupted, metadata: ["source": "audio_session_interruption"])
    }
#endif
}

#if canImport(CallKit) && (os(iOS) || targetEnvironment(macCatalyst))
extension PhoneCallMonitor: CXCallObserverDelegate {
    public func callObserver(_ callObserver: CXCallObserver, callChanged call: CXCall) {
        if call.hasEnded {
            if hasActiveCall {
                hasActiveCall = false
                emit(.phoneCallEnded)
            }
            return
        }

        if !hasActiveCall {
            hasActiveCall = true
            emit(.phoneCallStarted, metadata: ["direction": call.isOutgoing ? "outgoing" : "incoming"])
        }

        if call.isOnHold {
            emit(.phoneCallInterrupted, metadata: ["reason": "on_hold"])
        }
    }
}
#endif
