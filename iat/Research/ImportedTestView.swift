//
//  ImportedTestView.swift
//  iat
//
//  Tests a researcher adds from a file: what happened to an import, and the
//  page that shows what an imported test contains.
//

import IATCore
import SwiftUI

/// What the settings screen shows after the researcher picked a file.
enum ImportOutcome: Identifiable {
    case imported(ImportedTest)
    /// A study file: the test is in, and its settings wait for a yes or no.
    case study(ImportedTest, StudySettings)
    case rejected([String])

    var id: String {
        switch self {
        case let .imported(test): "imported-\(test.sha256)"
        case let .study(test, _): "study-\(test.sha256)"
        case let .rejected(reasons): "rejected-\(reasons.count)-\(reasons.first ?? "")"
        }
    }
}

extension ImportOutcome {
    /// Adds a file to the library, selects the new test, and says how it went.
    @MainActor
    static func importing(_ file: Result<Data, Error>, library: TestLibrary, model: AppModel,
                          strings: ImportStrings) -> ImportOutcome {
        do {
            let test = try library.add(file.get())
            model.setImported(library.definitions)
            model.selectedTestID = test.id
            return test.study.map { .study(test, $0) } ?? .imported(test)
        } catch let error as ImportError {
            return .rejected(error.messages)
        } catch {
            return .rejected([strings.cannotRead])
        }
    }
}

struct ImportedTestView: View {
    @Environment(AppModel.self) private var model
    @Environment(TestLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss
    @Environment(ResearchModel.self) private var research
    @State private var confirmsRemoval = false
    @State private var editing: EditorSession?
    @State private var studyFile: URL?
    /// The test as it was when the page opened; `current` follows an edit.
    let test: ImportedTest

    private var current: ImportedTest { library.imported.first { $0.id == test.id } ?? test }

    var body: some View {
        let test = current
        let strings = ImportStrings.for(model.language)
        let editorStrings = EditorStrings.for(model.language)
        let settings = StudySettings(showScoreToParticipant: research.showsScoreToParticipant,
                                     pairingOrder: research.chosenPairingOrder)
        let definition = test.definition
        let language = definition.language(for: [model.language])
        List {
            Section {
                LabeledContent(strings.identifier, value: definition.id)
                LabeledContent(strings.version, value: definition.version)
                LabeledContent(strings.languages, value: definition.languages.joined(separator: ", "))
                LabeledContent(strings.blocks, value: "\(definition.blocks.count)")
                LabeledContent(strings.trials, value: "\(definition.blocks.reduce(0) { $0 + $1.trials })")
                LabeledContent(strings.licence, value: definition.license)
            }
            Section(strings.categories) {
                ForEach(definition.categories, id: \.id) { category in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(category.label[language] ?? category.id)
                            .font(.headline)
                        let words = category.stimuli[language] ?? []
                        if !words.isEmpty {
                            Text(words.joined(separator: ", "))
                                .font(.subheadline)
                                .foregroundStyle(.readableSecondary)
                        }
                        if let pictures = category.pictures, !pictures.isEmpty {
                            PictureRow(definition: definition, names: pictures, language: language)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            if !definition.sources.isEmpty {
                Section(strings.sources) {
                    ForEach(definition.sources, id: \.self) { source in
                        Text(source).font(.subheadline)
                    }
                }
            }
            Section {
                Text(test.sha256)
                    .font(.footnote.monospaced())
                    .textSelection(.enabled)
                    .accessibilityIdentifier("testFileFingerprint")
            } header: {
                Text(strings.fingerprint)
            } footer: {
                Text(strings.fingerprintFooter)
            }
            Section {
                Button(editorStrings.edit) {
                    editing = EditorSession(draft: TestDraft(editing: definition), preferredLanguage: model.language)
                }
                .accessibilityIdentifier("editImportedTest")
                if let file = library.fileURL(forTestID: test.id) {
                    ShareLink(item: file) { Text(editorStrings.shareFile) }
                        .accessibilityIdentifier("shareTestFile")
                }
                if let studyFile {
                    ShareLink(item: studyFile) { Text(editorStrings.shareStudy) }
                        .accessibilityIdentifier("shareStudyFile")
                }
            } footer: {
                Text(editorStrings.shareStudyFooter)
            }
            Section {
                Button(strings.remove, role: .destructive) { confirmsRemoval = true }
                    .accessibilityIdentifier("removeImportedTest")
            }
        }
        .task(id: "\(test.sha256) \(settings)") {
            studyFile = try? TestLibrary.writeStudyFile(for: definition, settings: settings)
        }
        .sheet(item: $editing) { session in
            TestEditorView(session: session)
        }
        .navigationTitle(definition.displayName(in: language))
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(String(format: strings.removeQuestion, definition.displayName(in: language)),
                            isPresented: $confirmsRemoval, titleVisibility: .visible) {
            Button(strings.remove, role: .destructive) {
                library.remove(id: test.id)
                model.setImported(library.definitions)
                dismiss()
            }
            .accessibilityIdentifier("confirmRemoveImportedTest")
            Button(ResearchStrings.for(model.language).cancel, role: .cancel) {}
        } message: {
            Text(strings.removeWarning)
        }
    }
}

/// Text of the import screens, in the languages of the app.
/// The pictures of a category, small, in the order of the file.
private struct PictureRow: View {
    let definition: TestDefinition
    let names: [String]
    let language: String
    @State private var images: [String: UIImage] = [:]
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 44), spacing: 8)], alignment: .leading, spacing: 8) {
            ForEach(names, id: \.self) { name in
                Group {
                    if let image = images[name] {
                        Image(uiImage: image).resizable().scaledToFit().background(.white)
                    } else {
                        Color.clear
                    }
                }
                .frame(width: 44, height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .accessibilityLabel(definition.spokenText(for: name, language: language))
                .accessibilityIdentifier("picture-\(name)")
            }
        }
        .task(id: names) {
            images = PictureDecoder.images(of: definition, side: 44, displayScale: displayScale)
                .filter { names.contains($0.key) }
        }
    }
}

struct ImportStrings {
    var importTest: String
    var imported: String
    /// With the test's name in place of %@.
    var importedMessage: String
    var rejected: String
    /// With a count in place of %d.
    var moreProblems: String
    var cannotRead: String
    var studyQuestion: String
    var apply: String
    var notNow: String
    var identifier: String
    var version: String
    var languages: String
    var blocks: String
    var trials: String
    var licence: String
    var categories: String
    var sources: String
    var fingerprint: String
    var fingerprintFooter: String
    var remove: String
    /// With the test's name in place of %@.
    var removeQuestion: String
    var removeWarning: String

    static func `for`(_ language: String) -> ImportStrings {
        language == "it" ? .italian : .english
    }

    static let english = ImportStrings(
        importTest: "Import a test…",
        imported: "Test imported",
        importedMessage: "“%@” is now the selected test.",
        rejected: "This file can't be used",
        moreProblems: "…and %d more.",
        cannotRead: "The file could not be read.",
        studyQuestion: "Apply the study's settings?",
        apply: "Apply",
        notNow: "Not now",
        identifier: "Identifier",
        version: "Version",
        languages: "Languages",
        blocks: "Blocks",
        trials: "Trials",
        licence: "Licence",
        categories: "Categories",
        sources: "Sources",
        fingerprint: "File fingerprint (SHA-256)",
        fingerprintFooter: "Saved with every session of this test, so the data can be traced to this exact file. It is what “shasum -a 256” prints for the file.",
        remove: "Remove this test",
        removeQuestion: "Remove “%@”?",
        removeWarning: "Saved sessions are kept. The test can be imported again from its file.")

    static let italian = ImportStrings(
        importTest: "Importa un test…",
        imported: "Test importato",
        importedMessage: "«%@» è ora il test selezionato.",
        rejected: "Questo file non può essere usato",
        moreProblems: "…e altri %d.",
        cannotRead: "Non è stato possibile leggere il file.",
        studyQuestion: "Applicare le impostazioni dello studio?",
        apply: "Applica",
        notNow: "Non ora",
        identifier: "Identificativo",
        version: "Versione",
        languages: "Lingue",
        blocks: "Blocchi",
        trials: "Prove",
        licence: "Licenza",
        categories: "Categorie",
        sources: "Fonti",
        fingerprint: "Impronta del file (SHA-256)",
        fingerprintFooter: "Viene salvata con ogni sessione di questo test, così i dati si possono ricondurre esattamente a questo file. È ciò che «shasum -a 256» stampa per il file.",
        remove: "Rimuovi questo test",
        removeQuestion: "Rimuovere «%@»?",
        removeWarning: "Le sessioni salvate vengono conservate. Il test può essere importato di nuovo dal suo file.")
}

extension ImportStrings {
    /// The reasons a file was rejected, shortened to what an alert can show.
    func summary(of reasons: [String], limit: Int = 5) -> String {
        var lines = reasons.prefix(limit).map { "• \($0)" }
        if reasons.count > limit {
            lines.append(String(format: moreProblems, reasons.count - limit))
        }
        return lines.joined(separator: "\n")
    }

    /// What a study file would change, one setting per line.
    func summary(of study: StudySettings, for definition: TestDefinition, language: String) -> String {
        let research = ResearchStrings.for(language)
        var lines = [study.name, "\(research.researchMode): \(research.yes)"].compactMap { $0 }
        if let shows = study.showScoreToParticipant {
            lines.append("\(research.showScore): \(shows ? research.yes : research.no)")
        }
        if let order = study.pairingOrder {
            let testLanguage = definition.language(for: [language])
            lines.append("\(research.firstPairing): \(research.label(for: order, in: definition, language: testLanguage))")
        }
        return lines.joined(separator: "\n")
    }
}
