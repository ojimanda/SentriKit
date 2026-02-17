# SentriKit Monitor SDK

SentriKit is an iOS SDK for real-time session security monitoring.
It helps your app detect risky conditions (active call, screen capture, unstable network) and emit structured events so your app can decide what action to take.

## Overview

Primary use cases:
- Sensitive flows (login, payment, approval, KYC)
- Real-time context/risk signal detection
- Event-driven UX actions (warning, masking, pause flow)

Core architecture:
- `SentriKitMonitor` (facade)
- Monitor modules (`PhoneCallMonitor`, `ScreenCaptureMonitor`, `NetworkMonitor`)
- `MonitorOrchestrator`
- `RiskEngine`
- `EventDispatcher`

## Capability

Published events:
- `phoneCallStarted`, `phoneCallEnded`, `phoneCallInterrupted`
- `screenCaptureStarted`, `screenCaptureEnded`
- `networkOffline`, `networkOnline`, `networkUnstable`
- `riskElevated`, `riskRecovered`
- `monitorDegraded`

Key features:
- Real-time monitoring
- Delegate callback + closure callback
- Optional Combine publisher
- Configurable rule-based risk scoring
- Thread-safe start/stop orchestration

## Installation

### Swift Package Manager (Local)

In your app’s Xcode project:
1. `File` -> `Add Package Dependencies...`
2. Click `Add Local...`
3. Select this package folder
4. Add product: `SentriKitMonitor`

### Swift Package Manager (Remote)

If this repo is already published:
1. `File` -> `Add Package Dependencies...`
2. Enter the package repository URL
3. Select version/branch
4. Add product: `SentriKitMonitor`

## App Requirements

Use these minimum requirements when integrating into another app:

- Minimum iOS: `13.0`
- Minimum macOS (for package support): `10.15`
- Swift tools version: `5.9` (from `Package.swift`)
- Recommended Swift language in app: `Swift 5.9+`
- Recommended Xcode: `Xcode 15+`

Notes:
- Main runtime target is iOS app integration.
- Phone call monitoring relies on Apple APIs available on iOS / Mac Catalyst only.
- Screen capture monitoring relies on UIKit availability.
- Network monitoring uses `Network.framework`.

## Usage in App

### 1. Setup Bridge

```swift
import SwiftUI
import SentriKitMonitor

enum NetworkState {
    case online, offline, unstable
}

final class MonitorBridge: NSObject, ObservableObject, SentriKitMonitorDelegate {
    @Published var isOnCall = false
    @Published var isScreenCaptured = false
    @Published var networkState: NetworkState = .online

    var shouldBlock: Bool {
        isOnCall || isScreenCaptured || networkState != .online
    }

    var blockingMessage: String {
        if isScreenCaptured { return "Turn off screen recording / screen sharing to continue." }
        if isOnCall { return "Finish your phone call to continue." }
        if networkState != .online { return "Please restore a stable internet connection." }
        return ""
    }

    func start() {
        SentriKitMonitor.shared.delegate = self

        // Optional debug event stream
        SentriKitMonitor.shared.onEvent = { event in
            print("[SentriKit]", event.type.rawValue)
        }

        SentriKitMonitor.shared.start(configuration: .init(
            enablePhoneCallMonitor: true,
            enableScreenCaptureMonitor: true,
            enableNetworkMonitor: true,
            networkProbeInterval: 0.5,
            minimumSeverity: .low
        ))
    }

    func stop() {
        SentriKitMonitor.shared.stop()
    }

    func sentriKitMonitor(_ monitor: SentriKitMonitor, didReceive event: SecurityEvent) {
        switch event.type {
        case .phoneCallStarted: isOnCall = true
        case .phoneCallEnded: isOnCall = false
        case .screenCaptureStarted: isScreenCaptured = true
        case .screenCaptureEnded: isScreenCaptured = false
        case .networkOffline: networkState = .offline
        case .networkUnstable: networkState = .unstable
        case .networkOnline: networkState = .online
        default: break
        }
    }
}
```

### 2. Inject in `@main App`

```swift
import SwiftUI

@main
struct MyApp: App {
    @StateObject private var monitorBridge = MonitorBridge()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(monitorBridge)
                .task {
                    monitorBridge.start()
                }
        }
    }
}
```

### 3. Show Global Blocking UI (Root View)

```swift
import SwiftUI

struct ContentView: View {
    @EnvironmentObject var monitor: MonitorBridge

    var body: some View {
        ZStack {
            MainView()

            if monitor.shouldBlock {
                Color.black.opacity(0.45).ignoresSafeArea()
                VStack(spacing: 12) {
                    Text("Session Locked").font(.headline)
                    Text(monitor.blockingMessage)
                        .multilineTextAlignment(.center)
                }
                .padding(20)
                .background(.white)
                .cornerRadius(12)
                .padding(24)
            }
        }
    }
}
```

## Best Practices

- Start monitoring once at app lifecycle level (not per screen).
- Keep your bridge as `@StateObject` so it is not deallocated.
- Put blocker UI at a single root container (not every view).
- Validate network behavior on real devices (simulator can be inconsistent).
