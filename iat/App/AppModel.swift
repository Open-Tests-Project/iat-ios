//
//  AppModel.swift
//  iat
//

import Foundation
import IATCore
import Observation

/// The test the app gives and the language it speaks.
@Observable
final class AppModel {
    let definition: TestDefinition
    /// A language code of the definition, such as "en" or "it".
    let language: String

    var texts: TestDefinition.Texts { definition.texts[language]! }
    var strings: AppStrings { AppStrings.for(language) }

    init(definition: TestDefinition = AppModel.bundledDefinition(),
         preferredLanguages: [String] = Locale.preferredLanguages) {
        self.definition = definition
        self.language = definition.language(for: preferredLanguages)
    }

    static func bundledDefinition() -> TestDefinition {
        do {
            return try TestDefinition.bundled("gender-career")
        } catch {
            // The definition ships inside the app and is checked by IATCore's tests.
            fatalError("Bundled test definition is unusable: \(error)")
        }
    }
}
