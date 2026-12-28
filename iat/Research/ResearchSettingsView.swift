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
    @Environment(\.defaultMinListRowHeight) private var rowHeight
    @Environment(ResearchModel.self) private var research
    @Environment(TestLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss
    @State private var picksFile = false
    @State private var outcome: ImportOutcome?
    @State private var editing: EditorSession?

    var body: some View {
        @Bindable var model = model
        @Bindable var research = research
        let strings = AppStrings.for(model.language)
        let importStrings = ImportStrings.for(model.language)
        let editorStrings = EditorStrings.for(model.language)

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
                    Menu {
                        Button(editorStrings.standardTest) { write(.init(new: .standard, language: newTestLanguage, takenIDs: library.takenIDs)) }
                        Button(editorStrings.singleTargetTest) { write(.init(new: .singleTarget, language: newTestLanguage, takenIDs: library.takenIDs)) }
                        Section(editorStrings.copies) {
                            ForEach(model.tests, id: \.id) { test in
                                Button(String(format: editorStrings.copyOf, test.displayName(in: model.language))) {
                                    write(.init(copyOf: test, copySuffix: editorStrings.copySuffix, takenIDs: library.takenIDs))
                                }
                            }
                        }
                    } label: {
                        // The whole row opens the menu, not only its words. The form puts
                        // its margins around the label, where a tap opens nothing, so the
                        // label brings its own and is as tall as a row of the system.
                        Text(editorStrings.newTest)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 11)
                            .frame(maxWidth: .infinity, minHeight: rowHeight, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .listRowInsets(EdgeInsets())
                    .accessibilityIdentifier("newTest")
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
                    Text(editorStrings.yourTests)
                } footer: {
                    Text(editorStrings.yourTestsFooter)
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
                        ChoiceRow(title: strings.firstPairing, selection: $research.chosenPairingOrder,
                                  options: PairingOrder.allCases.map {
                                      ($0, strings.label(for: $0, in: model.definition, language: model.language))
                                  })
                        .accessibilityIdentifier("pairingOrderPicker")
                    } footer: {
                        Text(strings.firstPairingFooter)
                    }

                    Section {
                        LabeledContent(strings.timePoint) {
                            TextField(strings.timePointNone, text: $research.timePoint)
                                .multilineTextAlignment(.trailing)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .submitLabel(.done)
                                .accessibilityLabel(strings.timePoint)
                                .accessibilityIdentifier("timePointField")
                        }
                    } footer: {
                        Text(strings.timePointFooter)
                    }

                    Section {
                        ChoiceRow(title: strings.answers, selection: $research.chosenResponseInput,
                                  options: [(.touch, strings.answersTouch), (.keyboard, strings.answersKeyboard)])
                        .accessibilityIdentifier("answersPicker")
                    } footer: {
                        Text(strings.answersFooter)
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
            .sheet(item: $editing) { session in
                TestEditorView(session: session)
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(strings.done) { dismiss() }
                        .accessibilityIdentifier("settingsDone")
                }
            }
        }
    }

    /// A blank test starts in the language the app is showing, when there is a template for it.
    private var newTestLanguage: String { model.language == "it" ? "it" : "en" }

    private func write(_ draft: TestDraft) {
        editing = EditorSession(draft: draft, preferredLanguage: model.language)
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

/// A row of a form that offers a choice in a menu.
///
/// The system's own row keeps the choice on one line beside the title, and at
/// the accessibility text sizes it cuts it to a few letters. There the choice
/// goes under the title, and takes as many lines as it needs.
struct ChoiceRow<Value: Hashable>: View {
    let title: String
    @Binding var selection: Value
    let options: [(value: Value, name: String)]
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            Menu {
                picker.pickerStyle(.inline)
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.footnote)
                        .foregroundStyle(.readableSecondary)
                    HStack {
                        Text(options.first { $0.value == selection }?.name ?? "")
                            .foregroundStyle(.primary)
                        Spacer()
                        Image(systemName: "chevron.up.chevron.down")
                            .foregroundStyle(.readableSecondary)
                            .accessibilityHidden(true)
                    }
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .contentShape(Rectangle())
            }
            .tint(.primary) // a menu draws its label in the tint colour
        } else {
            picker
        }
    }

    private var picker: some View {
        Picker(title, selection: $selection) {
            ForEach(options, id: \.value) { option in
                Text(option.name).tag(option.value)
            }
        }
    }
}
