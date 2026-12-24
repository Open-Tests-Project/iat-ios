//
//  UITestSupport.swift
//  iat
//
//  Lets the UI tests start every scenario from a clean app. Debug builds only.
//

import Foundation
import IATCore

enum UITestSupport {
    /// With the launch argument `-UITestReset YES`, forgets the settings and
    /// deletes the saved sessions before the app reads them.
    @MainActor
    static func resetIfAsked() {
        #if DEBUG
        guard UserDefaults.standard.bool(forKey: "UITestReset") else { return }
        if let domain = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: domain)
        }
        try? FileManager.default.removeItem(at: ResearchModel.sessionsDirectory)
        try? FileManager.default.removeItem(at: TestLibrary.directory)
        #endif
    }

    /// A test file handed over by a UI test in the environment variable
    /// `UITEST_IMPORT_FILE` (base64). When present, "Import a test" uses it
    /// in place of the system's file picker, which a UI test cannot drive reliably.
    static var fileToImport: Data? {
        #if DEBUG
        ProcessInfo.processInfo.environment["UITEST_IMPORT_FILE"].flatMap { Data(base64Encoded: $0) }
        #else
        nil
        #endif
    }

    /// A picture handed over by a UI test in the environment variable
    /// `UITEST_PICTURE_FILE` (base64). When present, "Add pictures from
    /// Files" in the editor takes it in place of the system's file picker.
    static var pictureToAdd: Data? {
        #if DEBUG
        ProcessInfo.processInfo.environment["UITEST_PICTURE_FILE"].flatMap { Data(base64Encoded: $0) }
        #else
        nil
        #endif
    }

    /// With the launch argument `-UITestKeyboard YES` the app takes a keyboard
    /// to be connected: a UI test types its keys without one.
    static var pretendsAKeyboardIsConnected: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "UITestKeyboard")
        #else
        false
        #endif
    }

    /// The definition a session should run. With the launch argument
    /// `-UITestShortSession YES` every block shows each category once (22
    /// trials instead of 180 for a standard test, 14 for a single-target
    /// one), so a UI test can play a whole session quickly.
    static func definitionForSession(_ definition: TestDefinition) -> TestDefinition {
        #if DEBUG
        guard UserDefaults.standard.bool(forKey: "UITestShortSession") else { return definition }
        return definition.shortened()
        #else
        return definition
        #endif
    }
}
