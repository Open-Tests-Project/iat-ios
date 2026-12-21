//
//  UITestSupport.swift
//  iat
//
//  Lets the UI tests start every scenario from a clean app. Debug builds only.
//

import Foundation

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
        #endif
    }
}
