//
//  TestEditorView.swift
//  iat
//
//  Where a researcher writes a test or changes one: its name, categories,
//  words and texts. The blocks and the scoring come from the kind of test.
//  The rules live in IATCore's TestDraft; these are its screens.
//

import IATCore
import SwiftUI

/// One use of the editor.
struct EditorSession: Identifiable {
    let id = UUID()
    var draft: TestDraft
    /// The language the editor opens in.
    var language: String

    init(draft: TestDraft, preferredLanguage: String) {
        self.draft = draft
        language = draft.definition.language(for: [preferredLanguage])
    }
}

/// The test being written, held by reference.
///
/// Every screen of the editor changes the draft as it is at that moment. With
/// a binding to a value, a screen that had not been drawn again yet could
/// change an older copy and write it back: typing the words of a category
/// right after its label could take the label's last letter away.
@MainActor
@Observable
final class DraftStore {
    var draft: TestDraft

    init(_ draft: TestDraft) {
        self.draft = draft
    }
}

/// A screen of the editor: it reads and changes the draft through the store.
@MainActor
private protocol EditsDraft {
    var store: DraftStore { get }
}

extension EditsDraft {
    var draft: TestDraft {
        get { store.draft }
        nonmutating set { store.draft = newValue }
    }
}

struct TestEditorView: View, EditsDraft {
    @Environment(AppModel.self) private var model
    @Environment(TestLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss
    @State fileprivate var store: DraftStore
    @State private var language: String
    @State private var trial: TrialRun?
    @State private var confirmsDiscard = false
    @State private var showsWhatIsMissing = false
    @State private var failure: [String]?
    private let original: TestDraft

    private struct TrialRun: Identifiable {
        let id = UUID()
        let definition: TestDefinition
        let language: String
    }

    init(session: EditorSession) {
        _store = State(initialValue: DraftStore(session.draft))
        _language = State(initialValue: session.language)
        original = session.draft
    }

    var body: some View {
        let strings = EditorStrings.for(model.language)
        let definition = draft.definition
        NavigationStack {
            Form {
                Section {
                    EditorField(title: strings.name, id: "testName", value: definition.name[language] ?? "") {
                        draft.setName($0, language: language)
                    }
                    if draft.canChangeID {
                        EditorField(title: strings.identifier, id: "testIdentifier", value: definition.id) {
                            draft.setID($0)
                        }
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    } else {
                        LabeledContent(strings.identifier) {
                            Text(definition.id).foregroundStyle(.readableSecondary)
                        }
                        .accessibilityIdentifier("testIdentifier")
                    }
                    EditorField(title: strings.version, id: "testVersion", value: definition.version) {
                        draft.setVersion($0)
                    }
                    .autocorrectionDisabled()
                } footer: {
                    Text(draft.canChangeID ? strings.identifierFooter : strings.identifierFixedFooter).foregroundStyle(.readableSecondary)
                }

                Section {
                    if definition.languages.count > 1 {
                        Picker(strings.editedLanguage, selection: $language) {
                            ForEach(definition.languages, id: \.self) { code in
                                Text(Self.languageName(code, in: model.language)).tag(code)
                            }
                        }
                        .tint(.primary)
                        .accessibilityIdentifier("editedLanguage")
                    }
                    NavigationLink {
                        LanguagesEditor(store: store, language: $language, strings: strings, appLanguage: model.language)
                    } label: {
                        LabeledContent(strings.languages) {
                            Text(definition.languages.joined(separator: ", ")).foregroundStyle(.readableSecondary)
                        }
                    }
                    .accessibilityIdentifier("editLanguages")
                }

                Section {
                    ForEach(definition.categories.indices, id: \.self) { index in
                        NavigationLink {
                            CategoryEditor(store: store, index: index, language: language, strings: strings)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(strings.name(ofCategory: index, in: definition, language: language))
                                let count = definition.categories[index].stimuli[language]?.count ?? 0
                                let pictures = definition.categories[index].pictures?.count ?? 0
                                Text("\(strings.role(ofCategory: index, in: definition)) · \(String(format: strings.wordCount, count))"
                                     + (pictures > 0 ? " · \(String(format: strings.pictureCount, pictures))" : ""))
                                    .font(.footnote)
                                    .foregroundStyle(.readableSecondary)
                            }
                        }
                        .accessibilityIdentifier("editCategory\(index + 1)")
                    }
                } header: {
                    Text(strings.categories).foregroundStyle(.readableSecondary)
                } footer: {
                    Text(strings.categoriesFooter).foregroundStyle(.readableSecondary)
                }

                Section {
                    if definition.targets.count > 1 {
                        Picker(strings.target, selection: Binding(
                            get: { definition.reference.target },
                            set: { draft.setReference(target: $0, attribute: definition.reference.attribute) })) {
                            ForEach(definition.categories.indices.filter { definition.categories[$0].role == .target }, id: \.self) { index in
                                Text(strings.name(ofCategory: index, in: definition, language: language))
                                    .tag(definition.categories[index].id)
                            }
                        }
                        .tint(.primary)
                        .accessibilityIdentifier("referenceTarget")
                    }
                    Picker(strings.attribute, selection: Binding(
                        get: { definition.reference.attribute },
                        set: { draft.setReference(target: definition.reference.target, attribute: $0) })) {
                        ForEach(definition.categories.indices.filter { definition.categories[$0].role == .attribute }, id: \.self) { index in
                            Text(strings.name(ofCategory: index, in: definition, language: language))
                                .tag(definition.categories[index].id)
                        }
                    }
                    .tint(.primary)
                    .accessibilityIdentifier("referenceAttribute")
                } header: {
                    Text("\(strings.positiveScore): \(referencePairing(strings))").foregroundStyle(.readableSecondary)
                } footer: {
                    Text(strings.positiveScoreFooter).foregroundStyle(.readableSecondary)
                }

                Section {
                    NavigationLink(strings.startScreen) {
                        TextsEditor(store: store, language: language, title: strings.startScreen, fields: [
                            .init(strings.description, id: "textAbout", lines: true, about: true),
                            .init(strings.testType, \.testType, id: "textTestType"),
                            .init(strings.askName, \.enterParticipantName, id: "textAskName"),
                            .init(strings.startButton, \.start, id: "textStart"),
                        ])
                    }
                    .accessibilityIdentifier("editStartScreen")
                    NavigationLink(strings.instructions) {
                        InstructionsEditor(store: store, language: language, strings: strings)
                    }
                    .accessibilityIdentifier("editInstructions")
                    NavigationLink(strings.result) {
                        ResultTextsEditor(store: store, language: language, strings: strings)
                    }
                    .accessibilityIdentifier("editResult")
                    NavigationLink(strings.buttons) {
                        TextsEditor(store: store, language: language, title: strings.buttons, fields: [
                            .init(strings.continueButton, \.continue, id: "textContinue"),
                            .init(strings.leftButton, \.left, id: "textLeft"),
                            .init(strings.rightButton, \.right, id: "textRight"),
                            .init(strings.orWord, \.or, id: "textOr"),
                        ])
                    }
                    .accessibilityIdentifier("editButtons")
                } header: {
                    Text(strings.texts).foregroundStyle(.readableSecondary)
                }

                Section {
                    EditorField(title: "\(strings.licence), \(strings.licencePlaceholder)", id: "testLicence",
                                value: definition.license) {
                        draft.setLicense($0)
                    }
                    .autocorrectionDisabled()
                    VStack(alignment: .leading, spacing: 4) {
                        Text(strings.sources)
                            .font(.footnote)
                            .foregroundStyle(.readableSecondary)
                        ListField(lines: definition.sources, label: strings.sources, id: "testSources", minHeight: 90) { text in
                            draft.setSources(text.split(whereSeparator: \.isNewline)
                                .map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty })
                        }
                    }
                } header: {
                    Text(strings.file).foregroundStyle(.readableSecondary)
                } footer: {
                    Text("\(strings.sourcesFooter)\n\(String(format: strings.structure, definition.blocks.count, definition.blocks.reduce(0) { $0 + $1.trials }))").foregroundStyle(.readableSecondary)
                }

                Section {
                    IssueList(draft: draft, strings: strings)
                    Button {
                        if draft.isReady {
                            trial = TrialRun(definition: draft.cleanDefinition.shortened(), language: language)
                        } else {
                            showsWhatIsMissing = true
                        }
                    } label: {
                        ActionLabel(title: strings.tryIt, systemImage: "play.circle")
                    }
                    .accessibilityIdentifier("tryTest")
                } header: {
                    Text(strings.check).foregroundStyle(.readableSecondary)
                } footer: {
                    Text(strings.tryItFooter).foregroundStyle(.readableSecondary)
                }
            }
            .navigationTitle(draft.canChangeID ? strings.newTestTitle : strings.editTestTitle)
            .navigationBarTitleDisplayMode(.inline)
            .editorBar()
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        if draft == original { dismiss() } else { confirmsDiscard = true }
                    } label: {
                        Label(ResearchStrings.for(model.language).cancel, systemImage: "xmark")
                    }
                    .accessibilityIdentifier("cancelEditing")
                }
                ToolbarItem(placement: .confirmationAction) {
                    // Never disabled: a dead button far from the list of what
                    // is missing explains nothing, and its grey is hard to read.
                    Button {
                        if draft.isReady { save() } else { showsWhatIsMissing = true }
                    } label: {
                        Label(strings.save, systemImage: "checkmark")
                    }
                    .accessibilityIdentifier("saveTest")
                }
            }
            .confirmationDialog(strings.discardQuestion, isPresented: $confirmsDiscard, titleVisibility: .visible) {
                Button(strings.discard, role: .destructive) { dismiss() }
                    .accessibilityIdentifier("discardChanges")
            }
            .alert(strings.notReady, isPresented: $showsWhatIsMissing) {
                Button("OK") {}
            } message: {
                Text(ImportStrings.for(model.language).summary(
                    of: draft.issues.map { strings.text(for: $0, in: draft.definition) } + draft.otherProblems))
            }
            .alert(strings.cannotSave, isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } }),
                   presenting: failure) { _ in
                Button("OK") {}
            } message: { reasons in
                Text(ImportStrings.for(model.language).summary(of: reasons))
            }
        }
        .interactiveDismissDisabled(draft != original)
        .fullScreenCover(item: $trial) { run in
            TestFlowView(definition: run.definition, language: run.language, pairingOrder: .random,
                         participant: "", isTrialRun: true) { trial = nil }
        }
    }

    private func referencePairing(_ strings: EditorStrings) -> String {
        let definition = draft.definition
        func name(_ id: String) -> String {
            definition.categories.firstIndex { $0.id == id }
                .map { strings.name(ofCategory: $0, in: definition, language: language) } ?? id
        }
        return "\(name(definition.reference.target)) + \(name(definition.reference.attribute))"
    }

    /// Stores the test as a file of the library, as if it had been imported, and selects it.
    private func save() {
        do {
            let test = try library.add(draft.fileData())
            model.setImported(library.definitions)
            model.selectedTestID = test.id
            dismiss()
        } catch let error as ImportError {
            failure = error.messages
        } catch {
            failure = [EditorStrings.for(model.language).cannotSave]
        }
    }

    /// "Italian (it)", in the language of the app.
    static func languageName(_ code: String, in appLanguage: String) -> String {
        guard let name = Locale(identifier: appLanguage).localizedString(forLanguageCode: code) else { return code }
        return "\(name.prefix(1).uppercased())\(name.dropFirst()) (\(code))"
    }
}

// MARK: - Parts

/// A caption with a text field under it.
///
/// The field keeps its own text and hands every change over. It takes the
/// draft's value back only for a change that came from elsewhere (the id
/// following the name, a switch of language, result texts written again).
/// Bound straight to the draft, which is a step behind while someone types
/// quickly, a field loses letters.
private struct EditorField: View {
    let title: String
    let id: String
    /// Several lines: Return starts a new one.
    let lines: Bool
    /// A box of several lines, for long texts.
    let box: Bool
    let value: String
    let onEdit: (String) -> Void
    @State private var text: String
    @FocusState private var isFocused: Bool

    init(title: String, id: String, lines: Bool = false, box: Bool = false,
         value: String, onEdit: @escaping (String) -> Void) {
        self.title = title
        self.id = id
        self.lines = lines
        self.box = box
        self.value = value
        self.onEdit = onEdit
        _text = State(initialValue: value)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if !box {
                Text(title)
                    .font(.footnote)
                    .foregroundStyle(.readableSecondary)
                    .accessibilityHidden(true)
            }
            Group {
                if box {
                    TextEditor(text: $text).frame(minHeight: 170)
                } else if lines {
                    TextField("", text: $text, axis: .vertical).lineLimit(1...(text.isEmpty ? 1 : 8))
                } else {
                    // One line of text that may wrap, so a long one is never
                    // cut off at large text sizes. Return ends the editing.
                    // No placeholder: its pale grey is hard to read. The caption says what goes here.
                    // An empty field that may grow is drawn at its full height,
                    // so it is allowed to grow only once it holds text.
                    TextField("", text: $text, axis: .vertical)
                        .lineLimit(1...(text.isEmpty ? 1 : 4))
                        .submitLabel(.done)
                        .focused($isFocused)
                }
            }
            .accessibilityLabel(title)
            .accessibilityIdentifier(id)
        }
        .onChange(of: text) { _, new in
            var typed = new
            if !lines, !box, new.contains(where: \.isNewline) {
                // Return ends the editing. The letters that came with it are
                // handed over here and now, not left to a later change.
                typed = new.filter { !$0.isNewline }
                text = typed
                isFocused = false
            }
            if typed != value { onEdit(typed) }
        }
        .onChange(of: value) { old, new in
            // Take the draft's value only when the field was in step with it:
            // then the change came from elsewhere. While letters typed quickly
            // are still on their way, the draft is behind and must not win.
            if old == text, new != text { text = new }
        }
    }
}

/// The label of a button in a form row: its words in the colour of text, which
/// is easier to read than the accent colour, and an icon in the accent colour.
private struct ActionLabel: View {
    let title: String
    let systemImage: String

    var body: some View {
        // Not a Label: in a form row its title stays on one line, and large
        // text is then cut off. This text is free to wrap.
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: systemImage)
                .foregroundStyle(Color.accentColor)
                .accessibilityHidden(true)
            Text(title)
                .foregroundStyle(Color.primary)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .contentShape(Rectangle())
    }
}

/// A box for a list typed one item per line. It keeps the text as typed and
/// hands every change over, so that an empty line being typed is not lost.
private struct ListField: View {
    let label: String
    let id: String
    let minHeight: CGFloat
    let onChange: (String) -> Void
    @State private var text: String

    init(lines: [String], label: String, id: String, minHeight: CGFloat, onChange: @escaping (String) -> Void) {
        _text = State(initialValue: lines.joined(separator: "\n"))
        self.label = label
        self.id = id
        self.minHeight = minHeight
        self.onChange = onChange
    }

    var body: some View {
        TextEditor(text: $text)
            .frame(minHeight: minHeight)
            .accessibilityLabel(label)
            .accessibilityIdentifier(id)
            .onChange(of: text) { _, new in onChange(new) }
    }
}

/// What is left to fix, or that nothing is.
private struct IssueList: View {
    let draft: TestDraft
    let strings: EditorStrings
    /// Only the issues of one category, in its own screen.
    var category: Int?

    var body: some View {
        let issues = draft.issues.filter { issue in
            guard let category else { return true }
            switch issue {
            case let .noLabel(index, _), let .noWords(index, _), let .repeatedWord(_, index, _): return index == category
            case let .sharedWord(_, indices, _): return indices.contains(category)
            default: return false
            }
        }
        ForEach(issues, id: \.self) { issue in
            Label {
                Text(strings.text(for: issue, in: draft.definition))
            } icon: {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.readableWarning)
            }
            .accessibilityIdentifier("editorIssue")
        }
        if category == nil {
            ForEach(draft.otherProblems, id: \.self) { problem in
                Label {
                    Text(problem)
                } icon: {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.readableWarning)
                }
                .accessibilityIdentifier("editorIssue")
            }
            if draft.isReady {
                Label {
                    Text(strings.ready)
                } icon: {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(TestColors.attribute)
                }
                .accessibilityIdentifier("editorReady")
            }
        }
    }
}

// MARK: - Screens

private struct CategoryEditor: View, EditsDraft {
    let store: DraftStore
    let index: Int
    let language: String
    let strings: EditorStrings

    var body: some View {
        let category = draft.definition.categories[index]
        Form {
            Section {
                EditorField(title: strings.label, id: "categoryLabel", value: category.label[language] ?? "") {
                    draft.setLabel($0, category: index, language: language)
                }
            }
            Section {
                ListField(lines: category.stimuli[language] ?? [], label: strings.words, id: "categoryWords", minHeight: 220) { text in
                    draft.setWords(TestDraft.words(in: text), category: index, language: language)
                }
                .autocorrectionDisabled()
            } header: {
                Text("\(strings.words) · \(String(format: strings.wordCount, category.stimuli[language]?.count ?? 0))").foregroundStyle(.readableSecondary)
            } footer: {
                let pictures = category.pictures?.count ?? 0
                Text(strings.wordsFooter + (pictures > 0 ? "\n\n" + String(format: strings.picturesKept, pictures) : ""))
                    .foregroundStyle(.readableSecondary)
            }
            Section {
                IssueList(draft: draft, strings: strings, category: index)
            }
        }
        .navigationTitle(strings.role(ofCategory: index, in: draft.definition))
        .navigationBarTitleDisplayMode(.inline)
        .editorBar()
        .scrollDismissesKeyboard(.interactively)
    }
}

/// A screen of plain text fields of one language.
private struct TextsEditor: View, EditsDraft {
    struct Field: Identifiable {
        let title: String
        let path: WritableKeyPath<TestDefinition.Texts, String>?
        let id: String
        let lines: Bool

        init(_ title: String, _ path: WritableKeyPath<TestDefinition.Texts, String>? = nil,
             id: String, lines: Bool = false, about: Bool = false) {
            self.title = title
            self.path = about ? nil : path
            self.id = id
            self.lines = lines
        }
    }

    let store: DraftStore
    let language: String
    let title: String
    let fields: [Field]

    var body: some View {
        Form {
            ForEach(fields) { field in
                EditorField(title: field.title, id: field.id, lines: field.lines, value: value(of: field)) {
                    set($0, for: field)
                }
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .editorBar()
        .scrollDismissesKeyboard(.interactively)
    }

    /// A field without a path is the optional description.
    private func value(of field: Field) -> String {
        let texts = draft.definition.texts[language]
        return field.path.map { texts?[keyPath: $0] ?? "" } ?? texts?.about ?? ""
    }

    private func set(_ text: String, for field: Field) {
        if let path = field.path {
            draft.setText(text, for: path, language: language)
        } else {
            draft.setAbout(text, language: language)
        }
    }
}

private struct InstructionsEditor: View, EditsDraft {
    let store: DraftStore
    let language: String
    let strings: EditorStrings

    var body: some View {
        let definition = draft.definition
        Form {
            ForEach(definition.blocks.indices, id: \.self) { index in
                Section {
                    EditorField(title: String(format: strings.block, index + 1, definition.blocks[index].trials),
                                id: "instructions\(index + 1)", box: true,
                                value: definition.texts[language]?.instructions[index] ?? "") {
                        draft.setInstructions($0, block: index, language: language)
                    }
                } header: {
                    Text(String(format: strings.block, index + 1, definition.blocks[index].trials)).foregroundStyle(.readableSecondary)
                } footer: {
                    if index == definition.blocks.count - 1 { Text(strings.instructionsFooter).foregroundStyle(.readableSecondary) }
                }
            }
        }
        .navigationTitle(strings.instructions)
        .navigationBarTitleDisplayMode(.inline)
        .editorBar()
        .scrollDismissesKeyboard(.interactively)
    }
}

private struct ResultTextsEditor: View, EditsDraft {
    let store: DraftStore
    let language: String
    let strings: EditorStrings

    var body: some View {
        let texts = draft.definition.texts[language]
        Form {
            Section {
                field(strings.aboveScore, \.yourScore, id: "textYourScore")
                field(strings.beforeResultText, \.whichSuggests, id: "textWhichSuggests")
            }
            Section {
                ForEach((texts?.interpretation ?? []).indices, id: \.self) { index in
                    EditorField(title: EditorStrings.scoreRange(band: index, thresholds: draft.definition.scoring.thresholds),
                                id: "resultText\(index + 1)", lines: true,
                                value: texts?.interpretation[index] ?? "") {
                        draft.setResultText($0, band: index, language: language)
                    }
                }
                if draft.canWriteResultTexts(language: language) {
                    Button {
                        draft.writeResultTexts(language: language)
                    } label: {
                        ActionLabel(title: strings.writeFromNames, systemImage: "arrow.triangle.2.circlepath")
                    }
                    .accessibilityIdentifier("writeResultTexts")
                }
            } header: {
                Text(strings.resultTexts).foregroundStyle(.readableSecondary)
            } footer: {
                Text(strings.resultTextsFooter).foregroundStyle(.readableSecondary)
            }
            Section {
                field(strings.notValidText, \.notValid, id: "textNotValid", lines: true)
                field(strings.moreInfo, \.moreInfo, id: "textMoreInfo", lines: true)
                field(strings.nameLabel, \.participantName, id: "textNameLabel")
                field(strings.unknownName, \.unknownParticipant, id: "textUnknownName")
            }
        }
        .navigationTitle(strings.result)
        .navigationBarTitleDisplayMode(.inline)
        .editorBar()
        .scrollDismissesKeyboard(.interactively)
    }

    private func field(_ title: String, _ path: WritableKeyPath<TestDefinition.Texts, String>,
                       id: String, lines: Bool = false) -> some View {
        EditorField(title: title, id: id, lines: lines, value: draft.definition.texts[language]?[keyPath: path] ?? "") {
            draft.setText($0, for: path, language: language)
        }
    }
}

private struct LanguagesEditor: View, EditsDraft {
    let store: DraftStore
    @Binding var language: String
    let strings: EditorStrings
    let appLanguage: String
    @State private var code = ""
    /// The code the last tap on Add could not use.
    @State private var refused: String?

    var body: some View {
        let definition = draft.definition
        let typed = code.trimmingCharacters(in: .whitespaces).lowercased()
        Form {
            Section {
                ForEach(definition.languages, id: \.self) { existing in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(TestEditorView.languageName(existing, in: appLanguage))
                            if existing == definition.defaultLanguage {
                                Text(strings.defaultLanguage)
                                    .font(.footnote)
                                    .foregroundStyle(.readableSecondary)
                            }
                        }
                        Spacer()
                        if definition.languages.count > 1 {
                            Button(role: .destructive) {
                                draft.removeLanguage(existing)
                                if draft.definition.texts[language] == nil { language = draft.definition.defaultLanguage }
                            } label: {
                                Label(String(format: strings.removeLanguage, TestEditorView.languageName(existing, in: appLanguage)),
                                      systemImage: "trash")
                                    .labelStyle(.iconOnly)
                                    .frame(minWidth: 44, minHeight: 44)
                            }
                            .buttonStyle(.borderless)
                            .accessibilityIdentifier("removeLanguage-\(existing)")
                        }
                    }
                }
            }
            Section {
                EditorField(title: strings.languageCode, id: "languageCode", value: code) { code = $0 }
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Button {
                    if draft.addLanguage(typed) {
                        language = typed
                        code = ""
                        refused = nil
                    } else {
                        refused = typed
                    }
                } label: {
                    ActionLabel(title: strings.addLanguage, systemImage: "plus.circle")
                }
                .accessibilityIdentifier("addLanguage")
                if let refused {
                    Label {
                        Text(definition.texts[refused] != nil
                             ? String(format: strings.languageExists, TestEditorView.languageName(refused, in: appLanguage))
                             : String(format: strings.invalidLanguage, refused))
                    } icon: {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.readableWarning)
                    }
                    .accessibilityIdentifier("languageRefused")
                }
            } footer: {
                Text(strings.languagesFooter).foregroundStyle(.readableSecondary)
            }
        }
        .navigationTitle(strings.languages)
        .navigationBarTitleDisplayMode(.inline)
        .editorBar()
    }
}

extension ShapeStyle where Self == Color {
    /// An orange dark enough to stand out on a light background (about 5:1);
    /// the system's orange on a dark one.
    static var readableWarning: Color {
        Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? .systemOrange : UIColor(red: 0.70, green: 0.33, blue: 0, alpha: 1)
        })
    }
}

private extension View {
    /// The form ends at the bar instead of scrolling under it, where its text
    /// would show through, pale and mixed with the title. One point of padding
    /// is what keeps a scrolling view from reaching under the bar.
    func editorBar() -> some View {
        padding(.top, 1)
            .toolbarBackground(.visible, for: .navigationBar)
    }
}
