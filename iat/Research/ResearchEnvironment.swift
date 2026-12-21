//
//  ResearchEnvironment.swift
//  iat
//
//  What a saved session says about the device and about how its times were
//  measured. Keep the two clock descriptions in step with the test screens.
//

import IATCore
import UIKit

extension SessionRecord.Environment {
    /// How the test screens timestamp a stimulus.
    static let onsetClock = "CADisplayLink.targetTimestamp of the first frame after the stimulus was set (resolution: one display frame)"
    /// How the test screens timestamp a response.
    static let responseClock = "UITouch.timestamp at touch-down on the response button (same time base as the onset)"

    @MainActor
    static var current: SessionRecord.Environment {
        let info = Bundle.main.infoDictionary ?? [:]
        return SessionRecord.Environment(
            app: Bundle.main.bundleIdentifier ?? "iat",
            appVersion: info["CFBundleShortVersionString"] as? String ?? "",
            appBuild: info["CFBundleVersion"] as? String ?? "",
            deviceModel: hardwareModel,
            system: UIDevice.current.systemName,
            systemVersion: UIDevice.current.systemVersion,
            displayHz: Double(UIScreen.main.maximumFramesPerSecond),
            onsetClock: onsetClock,
            responseClock: responseClock)
    }

    /// The hardware identifier, such as `iPhone17,3`. In the simulator, the
    /// identifier of the simulated device.
    private static var hardwareModel: String {
        if let simulated = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] {
            return simulated
        }
        var system = utsname()
        uname(&system)
        return withUnsafeBytes(of: &system.machine) { bytes in
            String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
        }
    }
}
