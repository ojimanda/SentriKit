//
//  SentriKitTests.swift
//  SentriKitTests
//
//  Created by Yozi Reci Manda  on 17/02/26.
//

import XCTest
@testable import SentriKitMonitor

final class SentriKitTests: XCTestCase {
    final class MockMonitor: Monitor {
        var onSignal: ((MonitorSignal) -> Void)?
        private(set) var startCount = 0
        private(set) var stopCount = 0

        func start() { startCount += 1 }
        func stop() { stopCount += 1 }

        func emit(_ type: MonitorSignalType) {
            onSignal?(MonitorSignal(type: type))
        }
    }

    func testRiskEngineElevatesAndRecovers() {
        let engine = DefaultRiskEngine()

        let first = engine.process(signal: MonitorSignal(type: .screenCaptureStarted), currentScore: 0)
        XCTAssertEqual(first.newScore, 60)
        XCTAssertEqual(first.newLevel, .medium)
        XCTAssertEqual(first.events.first?.type, .riskElevated)

        let second = engine.process(signal: MonitorSignal(type: .phoneCallStarted), currentScore: first.newScore)
        XCTAssertEqual(second.newScore, 90)
        XCTAssertEqual(second.newLevel, .high)
        XCTAssertEqual(second.events.first?.type, .riskElevated)

        let third = engine.process(signal: MonitorSignal(type: .screenCaptureEnded), currentScore: second.newScore)
        XCTAssertEqual(third.newScore, 30)
        XCTAssertEqual(third.newLevel, .medium)
        XCTAssertEqual(third.events.first?.type, .riskRecovered)
    }

    func testMonitorLifecycleSnapshot() {
        let monitor = SentriKitMonitor(
            phoneCallMonitor: PhoneCallMonitor(),
            screenCaptureMonitor: ScreenCaptureMonitor(),
            networkMonitor: NetworkMonitor()
        )

        monitor.start()

        let runningExpectation = expectation(description: "running")
        DispatchQueue.global().asyncAfter(deadline: .now() + 0.05) {
            let snapshot = monitor.currentSnapshot()
            XCTAssertTrue(snapshot.isRunning)
            runningExpectation.fulfill()
        }

        wait(for: [runningExpectation], timeout: 1)

        monitor.stop()

        let stopExpectation = expectation(description: "stopped")
        DispatchQueue.global().asyncAfter(deadline: .now() + 0.05) {
            let snapshot = monitor.currentSnapshot()
            XCTAssertFalse(snapshot.isRunning)
            XCTAssertEqual(snapshot.riskScore, 0)
            XCTAssertEqual(snapshot.riskLevel, .low)
            stopExpectation.fulfill()
        }

        wait(for: [stopExpectation], timeout: 1)
    }

    func testStartWhileRunningReconfiguresWithoutLeakingMonitors() {
        let phone = MockMonitor()
        let capture = MockMonitor()
        let network = MockMonitor()
        let monitor = SentriKitMonitor(
            phoneCallMonitor: phone,
            screenCaptureMonitor: capture,
            networkMonitor: network
        )

        monitor.start()
        monitor.start(configuration: .init(enablePhoneCallMonitor: false, enableScreenCaptureMonitor: true, enableNetworkMonitor: false))

        let expectation = expectation(description: "reconfigured")
        DispatchQueue.global().asyncAfter(deadline: .now() + 0.1) {
            XCTAssertEqual(phone.startCount, 1)
            XCTAssertEqual(phone.stopCount, 1)
            XCTAssertEqual(capture.startCount, 2)
            XCTAssertEqual(capture.stopCount, 1)
            XCTAssertEqual(network.startCount, 1)
            XCTAssertEqual(network.stopCount, 1)
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 2)
    }

    func testMinimumSeverityFiltersDispatchButStillUpdatesRiskState() {
        let phone = MockMonitor()
        let capture = MockMonitor()
        let network = MockMonitor()
        let monitor = SentriKitMonitor(
            phoneCallMonitor: phone,
            screenCaptureMonitor: capture,
            networkMonitor: network
        )

        var events = [EventType]()
        monitor.onEvent = { events.append($0.type) }
        monitor.start(configuration: .init(minimumSeverity: .high))

        let emitExpectation = expectation(description: "risk-updated")
        DispatchQueue.global().asyncAfter(deadline: .now() + 0.1) {
            phone.emit(.phoneCallStarted)   // medium, should be filtered from dispatch
            network.emit(.networkOffline)   // high, should dispatch + move risk to high via accumulated score
            DispatchQueue.global().asyncAfter(deadline: .now() + 0.1) {
                let snapshot = monitor.currentSnapshot()
                XCTAssertEqual(snapshot.riskLevel, .high)
                XCTAssertTrue(events.contains(.networkOffline))
                XCTAssertTrue(events.contains(.riskElevated))
                XCTAssertFalse(events.contains(.phoneCallStarted))
                emitExpectation.fulfill()
            }
        }

        wait(for: [emitExpectation], timeout: 2)
    }
}
