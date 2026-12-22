//
//  ResearchSettingsView.swift
//  iat
//
//  The researcher's screen: which test to give, research mode and its
//  options, and the way to the saved sessions.
//

import IATCore
import SwiftUI
import UniformTypeIdentifiers

struct ResearchSettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(ResearchModel.self) private var research
    @Environment(TestLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss
    @State private var picksFile = false
    @State private var outcome: ImportOutcome?

    var body: some View {
        @Bindable var model = model
        @Bindable var research = research
        let strings = ResearchStrings.for(model.language)
        let importStrings = ImportStrings.for(model.language)

        NavigationStack {
            Form {
                Section(strings.test) {
                    Picker(strings.chooseTest, selection: $model.selectedTestID) {
                        ForEach(model.tests, id: \.id) { test in
                            Text(test.displayName(in: model.language)).tag(test.id)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                    .accessibilityIdentifier("settingsTestPicker")
                }

                Section {
                    ForEach(library.imported) { test in
                        NavigationLink {
                            ImportedTestView(test: test)
                        } label: {
                            LabeledContent(test.definition.displayName(in: model.language),
                                           value: test.definition.version)
                        }
                        .accessibilityIdentifier("importedTest")
                    }
                    Button(importStrings.importTest) {
                        // A UI test hands its file over directly; see UITestSupport.
                        if let data = UITestSupport.fileToImport {
                            finishImport(.success(data))
                        } else {
                            picksFile = true
                        }
                    }
                    .accessibilityIdentifier("importTest")
                } header: {
                    if !library.imported.isEmpty { Text(importStrings.importedTests) }
                } footer: {
                    Text(importStrings.importFooter)
                }

                Section {
                    Toggle(strings.researchMode, isOn: $research.isEnabled)
                        .accessibilityIdentifier("researchModeToggle")
                } footer: {
                    Text(strings.researchModeFooter)
                }

                if research.isEnabled {
                    Section {
                        Toggle(strings.showScore, isOn: $research.showsScoreToParticipant)
                            .accessibilityIdentifier("showScoreToggle")
                    } footer: {
                        Text(strings.showScoreFooter)
                    }

                    Section {
                        Picker(strings.firstPairing, selection: $research.chosenPairingOrder) {
                            ForEach(PairingOrder.allCases, id: \.self) { order in
                                Text(strings.label(for: order, in: model.definition, language: model.language))
                                    .tag(order)
                            }
                        }
                        .accessibilityIdentifier("pairingOrderPicker")
                    } footer: {
                        Text(strings.firstPairingFooter)
                    }
                }

                // Sessions stay reachable after research mode is switched off,
                // so that saved data can always be exported or deleted.
                if research.isEnabled || !research.sessions.isEmpty {
                    Section {
                        NavigationLink {
                            SavedSessionsView()
                        } label: {
                            LabeledContent(strings.savedSessions, value: "\(research.sessions.count)")
                        }
                        .accessibilityIdentifier("savedSessionsLink")
                    }
                }
            }
            .navigationTitle(strings.settings)
            .navigationBarTitleDisplayMode(.inline)
            .fileImporter(isPresented: $picksFile, allowedContentTypes: [.json]) { result in
                switch result {
                case let .success(url):
                    finishImport(Result { try TestLibrary.read(url) })
                case let .failure(error):
                    if (error as? CocoaError)?.code != .userCancelled { finishImport(.failure(error)) }
                }
            }
            .alert(importStrings.imported, isPresented: showing { if case .imported = $0 { true } else { false } },
                   presenting: outcome) { _ in
                Button("OK") {}
            } message: { outcome in
                if case let .imported(test) = outcome {
                    Text(String(format: importStrings.importedMessage, test.definition.displayName(in: model.language)))
                }
            }
            .alert(importStrings.studyQuestion, isPresented: showing { if case .study = $0 { true } else { false } },
                   presenting: outcome) { outcome in
                if case let .study(_, study) = outcome {
                    Button(importStrings.apply) { research.apply(study) }
                    Button(importStrings.notNow, role: .cancel) {}
                }
            } message: { outcome in
                if case let .study(test, study) = outcome {
                    Text(importStrings.summary(of: study, for: test.definition, language: model.language))
                }
            }
            .alert(importStrings.rejected, isPresented: showing { if case .rejected = $0 { true } else { false } },
                   presenting: outcome) { _ in
                Button("OK") {}
            } message: { outcome in
                if case let .rejected(reasons) = outcome {
                    Text(importStrings.summary(of: reasons))
                }
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(strings.done) { dismiss() }
                        .accessibilityIdentifier("settingsDone")
                }
            }
        }
    }

    private func finishImport(_ file: Result<Data, Error>) {
        outcome = .importing(file, library: library, model: model, strings: ImportStrings.for(model.language))
    }

    /// Whether the outcome of an import is of the kind an alert is for.
    private func showing(_ matches: @escaping (ImportOutcome) -> Bool) -> Binding<Bool> {
        Binding(get: { outcome.map(matches) ?? false },
                set: { if !$0 { outcome = nil } })
    }
}
