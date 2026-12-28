//
//  TestEditorView.swift
//  iat
//
//  Where a researcher writes a test or changes one: its name, categories,
//  words and texts. The blocks and the scoring come from the kind of test.
//  The rules live in IATCore's TestDraft; these are its screens.
//

import IATCore
import PhotosUI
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
                        ChoiceRow(title: strings.editedLanguage, selection: $language,
                                  options: definition.languages.map { ($0, Self.languageName($0, in: model.language)) })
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
                        ChoiceRow(title: strings.target, selection: Binding(
                            get: { definition.reference.target },
                            set: { draft.setReference(target: $0, attribute: definition.reference.attribute) }),
                            options: choices(of: .target, strings))
                        .tint(.primary)
                        .accessibilityIdentifier("referenceTarget")
                    }
                    ChoiceRow(title: strings.attribute, selection: Binding(
                        get: { definition.reference.attribute },
                        set: { draft.setReference(target: definition.reference.target, attribute: $0) }),
                        options: choices(of: .attribute, strings))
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
                            .fixedSize(horizontal: false, vertical: true)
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
                        Label(AppStrings.for(model.language).cancel, systemImage: "xmark")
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
                    .tint(Color(uiColor: Design.accentUnderWhite))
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

    /// The categories of one role, by what the editor calls them.
    private func choices(of role: TestDefinition.Category.Role, _ strings: EditorStrings) -> [(value: String, name: String)] {
        let definition = draft.definition
        return definition.categories.indices.filter { definition.categories[$0].role == role }.map {
            (definition.categories[$0].id, strings.name(ofCategory: $0, in: definition, language: language))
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
    /// Called when the field of one line is left.
    let onEnd: () -> Void
    @State private var text: String
    @FocusState private var isFocused: Bool

    init(title: String, id: String, lines: Bool = false, box: Bool = false,
         value: String, onEnd: @escaping () -> Void = {},
         onEdit: @escaping (String) -> Void) {
        self.title = title
        self.id = id
        self.lines = lines
        self.box = box
        self.value = value
        self.onEdit = onEdit
        self.onEnd = onEnd
        _text = State(initialValue: value)
    }

    /// The text as it is typed. Every change is handed over here and now, with
    /// the letters that came together with a Return. onChange(of:) comes only
    /// with the next drawing, and a screen left before that loses the last letters.
    private var typing: Binding<String> {
        Binding(get: { text }, set: { new in
            let before = withoutReturn(text), typed = withoutReturn(new)
            text = new
            // A Return on its own changes nothing: an identifier left with it
            // still follows the name.
            if typed != before { onEdit(typed) }
        })
    }

    /// In a field of one line a line break is only the Return that ends the editing.
    private func withoutReturn(_ text: String) -> String {
        lines || box ? text : text.filter { !$0.isNewline }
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
                    TextEditor(text: typing).frame(minHeight: 170)
                } else if lines {
                    TextField("", text: typing, axis: .vertical).lineLimit(1...(text.isEmpty ? 1 : 8))
                } else {
                    // One line of text that may wrap, so a long one is never
                    // cut off at large text sizes. Return ends the editing.
                    // No placeholder: its pale grey is hard to read. The caption says what goes here.
                    // An empty field that may grow is drawn at its full height,
                    // so it is allowed to grow only once it holds text.
                    TextField("", text: typing, axis: .vertical)
                        .lineLimit(1...(text.isEmpty ? 1 : 4))
                        .submitLabel(.done)
                        .focused($isFocused)
                }
            }
            .accessibilityLabel(title)
            .accessibilityIdentifier(id)
        }
        .onChange(of: text) { _, new in
            // Return ends the editing.
            let clean = withoutReturn(new)
            if clean != new {
                text = clean
                isFocused = false
            }
        }
        .onChange(of: isFocused) { _, focused in
            if !focused { onEnd() }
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
        TextEditor(text: Binding(get: { text }, set: { new in
            guard new != text else { return }
            text = new
            // Here and now, not in onChange(of:), which comes with the next
            // drawing: someone who typed quickly and went straight back left
            // before it, and the last letters were on screen but not in the test.
            onChange(new)
        }))
            .frame(minHeight: minHeight)
            .accessibilityLabel(label)
            .accessibilityIdentifier(id)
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
            case let .pictureNamedAsWord(name):
                return (draft.definition.categories[category].pictures ?? []).contains(name)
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
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.interface(.positive))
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
    @Environment(\.displayScale) private var displayScale
    /// The side of a picture in the list, which grows with the text.
    @ScaledMetric private var thumbnail: CGFloat = 44
    @State private var images: [String: UIImage] = [:]
    @State private var picked: [PhotosPickerItem] = []
    @State private var picksFiles = false
    @State private var isAdding = false
    @State private var notice: String?

    /// A picture someone picked: a name to start from, and how to read its file.
    private struct Source: Sendable {
        var name: String
        var load: @Sendable () async -> Data?
    }

    var body: some View {
        let category = draft.definition.categories[index]
        let pictures = category.pictures ?? []
        Form {
            Section {
                EditorField(title: strings.label, id: "categoryLabel", value: category.label[language] ?? "") {
                    draft.setLabel($0, category: index, language: language)
                }
            }
            Section {
                // A category of pictures needs less room for words, and its pictures more.
                ListField(lines: category.stimuli[language] ?? [], label: strings.words, id: "categoryWords",
                          minHeight: pictures.isEmpty ? 220 : 110) { text in
                    draft.setWords(TestDraft.words(in: text), category: index, language: language)
                }
                .autocorrectionDisabled()
            } header: {
                Text("\(strings.words) · \(String(format: strings.wordCount, category.stimuli[language]?.count ?? 0))").foregroundStyle(.readableSecondary)
            } footer: {
                Text(strings.wordsFooter).foregroundStyle(.readableSecondary)
            }
            Section {
                // By their place, not their name: a picture renamed in its
                // own screen must stay the same row, or that screen closes.
                ForEach(Array(pictures.enumerated()), id: \.offset) { position, name in
                    NavigationLink {
                        PictureEditor(store: store, category: index, position: position, language: language, strings: strings)
                    } label: {
                        pictureLabel(name)
                    }
                    .accessibilityIdentifier("picture-\(name)")
                    .swipeActions {
                        Button(role: .destructive) {
                            draft.removePicture(name)
                        } label: {
                            Label(strings.removePicture, systemImage: "trash")
                        }
                    }
                }
                PhotosPicker(selection: $picked, maxSelectionCount: 30, matching: .images) {
                    ActionLabel(title: strings.addFromPhotos, systemImage: "photo.on.rectangle")
                }
                .accessibilityIdentifier("addFromPhotos")
                Button {
                    if let file = UITestSupport.pictureToAdd {
                        add([Source(name: "Test picture") { file }])
                    } else {
                        picksFiles = true
                    }
                } label: {
                    ActionLabel(title: strings.addFromFiles, systemImage: "folder")
                }
                .accessibilityIdentifier("addFromFiles")
                if isAdding {
                    HStack(spacing: 12) {
                        ProgressView()
                        Text(strings.addingPictures).foregroundStyle(.readableSecondary)
                    }
                }
                if let notice {
                    Label {
                        Text(notice)
                    } icon: {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.readableWarning)
                    }
                    .accessibilityIdentifier("pictureNotice")
                }
            } header: {
                Text("\(strings.pictures) · \(String(format: strings.pictureCount, pictures.count))").foregroundStyle(.readableSecondary)
            } footer: {
                Text(strings.picturesFooter).foregroundStyle(.readableSecondary)
            }
            Section {
                IssueList(draft: draft, strings: strings, category: index)
            }
        }
        .navigationTitle(strings.role(ofCategory: index, in: draft.definition))
        .navigationBarTitleDisplayMode(.inline)
        .editorBar()
        .scrollDismissesKeyboard(.interactively)
        .onChange(of: picked) { _, items in
            guard !items.isEmpty else { return }
            picked = []
            // Photos gives a picture no name worth keeping: "picture", "picture-2"…
            add(items.map { item in Source(name: "") { try? await item.loadTransferable(type: Data.self) } })
        }
        .fileImporter(isPresented: $picksFiles, allowedContentTypes: [.image], allowsMultipleSelection: true) { result in
            guard case let .success(urls) = result else { return }
            add(urls.map { url in
                Source(name: url.deletingPathExtension().lastPathComponent) { Self.contents(of: url) }
            })
        }
        .task(id: pictures) {
            // Decoded once, large enough for the largest text size.
            var shown: [String: UIImage] = [:]
            for name in pictures {
                shown[name] = images[name] ?? draft.definition.pictures?[name]?.bytes.flatMap {
                    PictureDecoder.image(from: $0, maxPixels: Int((120 * displayScale).rounded(.up)))
                }
            }
            images = shown
        }
    }

    private func pictureLabel(_ name: String) -> some View {
        let description = (draft.definition.pictures?[name]?.description?[language] ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return HStack(spacing: 12) {
            Group {
                if let image = images[name] {
                    Image(uiImage: image).resizable().scaledToFit().background(.white)
                } else {
                    Color.clear
                }
            }
            .frame(width: min(thumbnail, 120), height: min(thumbnail, 120))
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                Text(description.isEmpty ? strings.noDescription : description)
                    .font(.footnote)
                    .foregroundStyle(.readableSecondary)
            }
        }
    }

    /// Makes each picked picture fit and adds it, one after the other, and
    /// says how many could not be taken.
    private func add(_ sources: [Source]) {
        isAdding = true
        notice = nil
        Task {
            var unreadable = 0
            var leftOut = 0
            for source in sources {
                let file = await Task.detached(priority: .userInitiated) { () -> Data? in
                    guard let picked = await source.load() else { return nil }
                    return PictureMaker.file(from: picked)
                }.value
                guard let file else {
                    unreadable += 1
                    continue
                }
                switch draft.pictureRefusal(for: file) {
                case nil: draft.addPicture(file: file, named: source.name, category: index)
                case .tooManyPictures: leftOut += 1
                case .notAPicture, .pictureTooLarge: unreadable += 1
                }
            }
            isAdding = false
            let lines = [unreadable > 0 ? String(format: strings.unreadablePictures, unreadable) : nil,
                         leftOut > 0 ? String(format: strings.noRoomForPictures, leftOut) : nil].compactMap { $0 }
            notice = lines.isEmpty ? nil : lines.joined(separator: "\n")
        }
    }

    /// The bytes of a file picked in Files, which is outside the app's own folders.
    nonisolated private static func contents(of url: URL) -> Data? {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        return try? Data(contentsOf: url)
    }
}

/// One picture of a category: its name in the data, what it shows, and the
/// way to take it out. The picture is the one at a place in the category's
/// list, so that it stays the same picture when its name changes.
private struct PictureEditor: View, EditsDraft {
    let store: DraftStore
    let category: Int
    let position: Int
    let language: String
    let strings: EditorStrings
    @Environment(\.dismiss) private var dismiss
    @Environment(\.displayScale) private var displayScale
    @State private var image: UIImage?
    @State private var facts: String?
    @State private var nameIsRefused = false
    @State private var isRemoved = false
    /// The name the picture had when its name was last at rest: when this
    /// screen opened, or when the field was last left. A name that is
    /// refused leaves the picture with this one.
    @State private var nameAtRest: String?

    private var name: String? {
        guard !isRemoved, draft.definition.categories.indices.contains(category) else { return nil }
        let names = draft.definition.categories[category].pictures ?? []
        return names.indices.contains(position) ? names[position] : nil
    }

    var body: some View {
        Form {
            if let name, let picture = draft.definition.pictures?[name] {
                let description = picture.description?[language] ?? ""
                Section {
                    Group {
                        if let image {
                            Image(uiImage: image).resizable().scaledToFit()
                        } else {
                            Color.clear
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 220)
                    .background(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .accessibilityElement()
                    .accessibilityLabel(description.isEmpty ? name : description)
                    .accessibilityAddTraits(.isImage)
                    .accessibilityIdentifier("picturePreview")
                } footer: {
                    if let facts { Text(facts).foregroundStyle(.readableSecondary) }
                }
                Section {
                    EditorField(title: strings.name, id: "pictureName", value: name,
                                onEnd: { nameAtRest = self.name }) { text in
                        // The name as it is now, not as it was when this screen
                        // was last drawn: letters typed quickly come faster than that.
                        guard let current = self.name else { return }
                        nameIsRefused = draft.renamePicture(current, to: text) == nil
                        // The picture has taken every name on the way to the one
                        // refused ("appl" on the way to "apple"). It goes back to
                        // the name it had before, not to a piece of a word.
                        if nameIsRefused, let before = nameAtRest, before != current {
                            draft.renamePicture(current, to: before)
                        }
                    }
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    if nameIsRefused {
                        Label {
                            Text(String(format: strings.pictureNameRefused, name))
                        } icon: {
                            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.readableWarning)
                        }
                        .accessibilityIdentifier("pictureNameRefused")
                    }
                } footer: {
                    Text(String(format: strings.pictureNameFooter, name)).foregroundStyle(.readableSecondary)
                        .accessibilityIdentifier("pictureNameFooter")
                }
                Section {
                    EditorField(title: strings.pictureDescription, id: "pictureDescription", value: description) {
                        guard let current = self.name else { return }
                        draft.setPictureDescription($0, picture: current, language: language)
                    }
                } footer: {
                    Text(strings.pictureDescriptionFooter).foregroundStyle(.readableSecondary)
                }
                Section {
                    Button(role: .destructive) {
                        if let current = self.name { draft.removePicture(current) }
                        isRemoved = true
                        dismiss()
                    } label: {
                        Text(strings.removePicture)
                    }
                    .accessibilityIdentifier("removePicture")
                }
            }
        }
        .navigationTitle(strings.picture)
        .navigationBarTitleDisplayMode(.inline)
        .editorBar()
        .scrollDismissesKeyboard(.interactively)
        .task {
            nameAtRest = name
            guard let name, let picture = draft.definition.pictures?[name], let file = picture.bytes else { return }
            image = PictureDecoder.image(from: file, maxPixels: Int((320 * displayScale).rounded(.up)))
            if let size = PictureMaker.pixelSize(of: file) {
                facts = String(format: strings.pictureFacts, size.width, size.height, max(1, file.count / 1024),
                               picture.type == TestDefinition.Picture.png ? "PNG" : "JPEG")
            }
        }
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
    static var readableWarning: Color { .interface(.warning) }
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
