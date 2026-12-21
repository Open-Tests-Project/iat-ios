//
//  IATApp.swift
//  iat
//

import SwiftUI

@main
struct IATApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            StartView()
                .environment(model)
        }
    }
}
