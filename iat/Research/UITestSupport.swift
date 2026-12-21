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
        #endif
    }

    /// The definition a session should run. With the launch argument
    /// `-UITestShortSession YES` every block shows each category once (22
    /// trials instead of 180), so a UI test can play a whole session quickly.
    static func definitionForSession(_ definition: TestDefinition) -> TestDefinition {
        #if DEBUG
        guard UserDefaults.standard.bool(forKey: "UITestShortSession") else { return definition }
        var short = definition
        for index in short.blocks.indices {
            short.blocks[index].trials = short.blocks[index].left.count + short.blocks[index].right.count
        }
        return short
        #else
        return definition
        #endif
    }
}
