//
//  AppModel.swift
//  iat
//

import Foundation
import IATCore
import Observation

/// The tests the app can give, the one selected, and the language it speaks.
@Observable
final class AppModel {
    static let selectedTestKey = "selectedTestID"
    static let defaultTestID = "gender-career"

    /// Every test the app can give, in the order of the picker: the tests
    /// that come with the app, then the ones a researcher imported.
    private(set) var tests: [TestDefinition]
    @ObservationIgnored private let builtIn: [TestDefinition]
    private(set) var definition: TestDefinition
    /// A language code of the definition, such as "en" or "it".
    private(set) var language: String

    @ObservationIgnored private let preferredLanguages: [String]
    @ObservationIgnored private let defaults: UserDefaults

    var texts: TestDefinition.Texts { definition.texts[language]! }
    var strings: AppStrings { AppStrings.for(language) }

    /// The id of the test to give. The choice is remembered between launches;
    /// an id the app does not have is ignored.
    var selectedTestID: String {
        get { definition.id }
        set {
            guard newValue != definition.id, let chosen = tests.first(where: { $0.id == newValue }) else { return }
            definition = chosen
            language = chosen.language(for: preferredLanguages)
            defaults.set(chosen.id, forKey: Self.selectedTestKey)
        }
    }

    init(tests builtIn: [TestDefinition] = AppModel.bundledTests(),
         imported: [TestDefinition] = [],
         preferredLanguages: [String] = Locale.preferredLanguages,
         defaults: UserDefaults = .standard) {
        precondition(!builtIn.isEmpty, "the app needs at least one test")
        let tests = builtIn + imported
        let remembered = defaults.string(forKey: Self.selectedTestKey)
        let definition = tests.first { $0.id == remembered }
            ?? tests.first { $0.id == Self.defaultTestID }
            ?? tests[0]
        self.builtIn = builtIn
        self.tests = tests
        self.definition = definition
        self.language = definition.language(for: preferredLanguages)
        self.preferredLanguages = preferredLanguages
        self.defaults = defaults
    }

    /// Replaces the imported tests. The selected test stays selected, with its
    /// new content if it was imported again; if it was removed, the app goes
    /// back to the default test.
    func setImported(_ imported: [TestDefinition]) {
        tests = builtIn + imported
        let chosen = tests.first { $0.id == definition.id }
            ?? tests.first { $0.id == Self.defaultTestID }
            ?? tests[0]
        if chosen.id != definition.id {
            defaults.set(chosen.id, forKey: Self.selectedTestKey)
        }
        definition = chosen
        language = chosen.language(for: preferredLanguages)
    }

    /// The bundled tests, the default one first.
    static func bundledTests() -> [TestDefinition] {
        do {
            let all = try TestDefinition.allBundled()
            return all.filter { $0.id == defaultTestID } + all.filter { $0.id != defaultTestID }
        } catch {
            // The definitions ship inside the app and are checked by IATCore's tests.
            fatalError("A bundled test definition is unusable: \(error)")
        }
    }
}
