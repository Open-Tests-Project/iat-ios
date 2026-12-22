//
//  IATApp.swift
//  iat
//

import SwiftUI

@main
struct IATApp: App {
    @State private var model: AppModel
    @State private var research: ResearchModel
    @State private var library: TestLibrary

    init() {
        UITestSupport.resetIfAsked()
        let library = TestLibrary()
        let research = ResearchModel()
        research.testFileSHA256 = { [library] id in library.fileSHA256(forTestID: id) }
        _library = State(initialValue: library)
        _model = State(initialValue: AppModel(imported: library.definitions))
        _research = State(initialValue: research)
    }

    var body: some Scene {
        WindowGroup {
            StartView()
                .environment(model)
                .environment(research)
                .environment(library)
        }
    }
}
