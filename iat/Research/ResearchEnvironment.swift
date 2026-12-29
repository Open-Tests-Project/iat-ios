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
    static func responseClock(for input: SessionRecord.ResponseInput) -> String {
        switch input {
        case .touch: "UITouch.timestamp at touch-down on the response button (same time base as the onset)"
        case .keyboard: "UIPress.timestamp at key-down of the E or I key of a hardware keyboard (same time base as the onset; the keyboard's own delay is not measured)"
        }
    }

    /// The size of the app's window now, in points.
    @MainActor
    static var currentWindowSize: CGSize? {
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
        return (windows.first(where: \.isKeyWindow) ?? windows.first)?.bounds.size
    }

    /// The system's text size setting, as the factor it applies to body text:
    /// 1 when untouched (body text of 17 points), to two decimals.
    @MainActor
    static var currentTextScale: Double {
        let size = UIFont.preferredFont(forTextStyle: .body, compatibleWith: UITraitCollection(
            preferredContentSizeCategory: UIApplication.shared.preferredContentSizeCategory)).pointSize
        return (Double(size) / 17 * 100).rounded() / 100
    }

    /// - Parameters:
    ///   - window: the size of the app's window when the session started.
    ///   - textScale: the text size setting when the session started.
    @MainActor
    static func current(answeredWith input: SessionRecord.ResponseInput,
                        window: CGSize? = nil, textScale: Double? = nil) -> SessionRecord.Environment {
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
            responseClock: responseClock(for: input),
            responseInput: input,
            windowWidth: window.map { Double($0.width) }, windowHeight: window.map { Double($0.height) },
            textScale: textScale, measurementVersion: IATCore.measurementVersion)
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
