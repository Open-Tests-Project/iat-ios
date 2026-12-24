import Foundation

/// A test being written or changed by hand, for an editor.
///
/// The draft owns a `TestDefinition` and changes it through methods that keep
/// it coherent: the test's id follows its name until someone types an id, a
/// category's id follows its label, and the result texts are rewritten from
/// the category labels until someone edits them. The block structure and the
/// scoring rules are not edited here: they come from a template or from the
/// test the draft was copied from.
public struct TestDraft: Sendable, Equatable {
    public enum Kind: String, Sendable, CaseIterable {
        /// Two targets and two attributes, in seven blocks.
        case standard
        /// One target and two attributes (Single-Target IAT).
        case singleTarget = "single-target"
    }

    /// Something to put right before the draft can be saved. Categories are
    /// given by their position in the definition.
    public enum Issue: Sendable, Hashable {
        case noName(language: String)
        case invalidID
        /// Another test already has this id.
        case idTaken
        case noVersion
        case noLabel(category: Int, language: String)
        case noWords(category: Int, language: String)
        case repeatedWord(String, category: Int, language: String)
        case sharedWord(String, categories: [Int], language: String)
        /// The text of the start or of the continue button is empty.
        case noButtonText(language: String)
        case invalidLanguage(String)
    }

    public private(set) var definition: TestDefinition
    /// Ids the test may not take: those of the tests that come with the app
    /// and, for a new test, of the other tests on the device.
    public var takenIDs: Set<String>
    /// False when the draft changes a test that exists: its id is what identifies it.
    public let canChangeID: Bool
    /// The id is rewritten from the name in the default language.
    public private(set) var idFollowsName: Bool
    /// Languages whose result texts are rewritten whenever a label changes.
    public private(set) var writtenResultTexts: Set<String> = []
    /// The template of a draft that started blank, used again when a language is added.
    private let template: Kind?

    // MARK: Starting a draft

    /// A blank test of a kind, in one language. Languages the templates do
    /// not have start from the English texts.
    public init(new kind: Kind, language: String, takenIDs: Set<String> = []) {
        var definition = Template.of(kind).definition
        let source = definition.texts[language] == nil ? "en" : language
        definition.name = [language: definition.name[source] ?? ""]
        definition.texts = [language: definition.texts[source]!]
        for index in definition.categories.indices {
            definition.categories[index].label = [language: ""]
            definition.categories[index].stimuli = [language: []]
        }
        definition.defaultLanguage = language
        self.definition = definition
        self.takenIDs = takenIDs
        canChangeID = true
        idFollowsName = true
        template = kind
        self.definition.id = freeID(Self.newTestID)
        writeResultTexts(language: language)
    }

    /// A copy of a test, to change into a new one.
    /// - Parameter copySuffix: added to the name in every language, such as "(copy)".
    public init(copyOf source: TestDefinition, copySuffix: String = "(copy)", takenIDs: Set<String> = []) {
        var definition = source
        for language in definition.name.keys {
            definition.name[language] = "\(definition.name[language]!) \(copySuffix)"
        }
        definition.version = "1.0.0"
        definition.reference.note = nil
        definition.sources.append("Based on “\(source.displayName(in: source.defaultLanguage))” (\(source.id), version \(source.version)).")
        self.definition = definition
        self.takenIDs = takenIDs
        canChangeID = true
        idFollowsName = true
        template = nil
        self.definition.id = freeID(Self.slug(definition.name[definition.defaultLanguage] ?? ""))
    }

    /// A test that exists, to change in place. Its id stays.
    public init(editing definition: TestDefinition) {
        self.definition = definition
        takenIDs = []
        canChangeID = false
        idFollowsName = false
        template = nil
    }

    // MARK: Name, id, version

    /// Sets the name and the title participants see, which an editor shows as one.
    public mutating func setName(_ name: String, language: String) {
        guard definition.texts[language] != nil else { return }
        definition.name[language] = name
        definition.texts[language]!.title = name
        if idFollowsName, language == definition.defaultLanguage {
            definition.id = freeID(Self.slug(name))
        }
    }

    /// Sets the id as typed. From then on it no longer follows the name.
    public mutating func setID(_ id: String) {
        guard canChangeID else { return }
        idFollowsName = false
        definition.id = id
    }

    public mutating func setVersion(_ version: String) { definition.version = version }
    public mutating func setLicense(_ license: String) { definition.license = license }
    public mutating func setSources(_ sources: [String]) { definition.sources = sources }

    // MARK: Categories

    /// Sets a category's label. In the default language the category's id
    /// follows, because the id is what the data files show.
    public mutating func setLabel(_ label: String, category index: Int, language: String) {
        guard definition.categories.indices.contains(index), definition.texts[language] != nil else { return }
        definition.categories[index].label[language] = label
        if language == definition.defaultLanguage { renameCategory(at: index, after: label) }
        if writtenResultTexts.contains(language) { writeResultTexts(language: language) }
    }

    public mutating func setWords(_ words: [String], category index: Int, language: String) {
        guard definition.categories.indices.contains(index), definition.texts[language] != nil else { return }
        definition.categories[index].stimuli[language] = words
    }

    /// The words of a list someone typed or pasted: one per line, or
    /// separated by commas or semicolons.
    public static func words(in text: String) -> [String] {
        text.split(whereSeparator: { $0.isNewline || $0 == "," || $0 == ";" })
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    /// Which pairing a positive score stands for.
    public mutating func setReference(target: String, attribute: String) {
        guard definition.category(target)?.role == .target,
              definition.category(attribute)?.role == .attribute else { return }
        definition.reference.target = target
        definition.reference.attribute = attribute
        for language in writtenResultTexts { writeResultTexts(language: language) }
    }

    // MARK: Texts

    public mutating func setText(_ text: String, for field: WritableKeyPath<TestDefinition.Texts, String>, language: String) {
        definition.texts[language]?[keyPath: field] = text
    }

    /// The optional description of the test. An empty one is left out of the file.
    public mutating func setAbout(_ about: String, language: String) {
        definition.texts[language]?.about = Self.isBlank(about) ? nil : about
    }

    public mutating func setInstructions(_ text: String, block index: Int, language: String) {
        guard definition.texts[language]?.instructions.indices.contains(index) == true else { return }
        definition.texts[language]!.instructions[index] = text
    }

    /// Sets one of the result texts by hand. The texts of that language are
    /// then no longer rewritten when a label changes.
    public mutating func setResultText(_ text: String, band index: Int, language: String) {
        guard definition.texts[language]?.interpretation.indices.contains(index) == true else { return }
        definition.texts[language]!.interpretation[index] = text
        writtenResultTexts.remove(language)
    }

    /// Whether the result texts of a language can be written from the
    /// category labels: there are patterns for English and Italian.
    public func canWriteResultTexts(language: String) -> Bool {
        patterns(for: language) != nil && definition.texts[language] != nil
    }

    /// Writes the result texts of a language from the category labels, and
    /// keeps them in step with the labels until one is edited by hand.
    @discardableResult
    public mutating func writeResultTexts(language: String) -> Bool {
        guard let patterns = patterns(for: language), definition.texts[language] != nil else { return false }
        func label(_ category: TestDefinition.Category?) -> String {
            (category?.label[language] ?? "").trimmingCharacters(in: .whitespaces)
        }
        let reference = definition.reference
        let values = [
            "{target}": label(definition.category(reference.target)),
            "{otherTarget}": label(definition.targets.first { $0.id != reference.target }),
            "{attribute}": label(definition.category(reference.attribute)),
            "{otherAttribute}": label(definition.attributes.first { $0.id != reference.attribute }),
        ]
        definition.texts[language]!.interpretation = patterns.map { pattern in
            values.reduce(pattern) { $0.replacingOccurrences(of: $1.key, with: $1.value) }
        }
        writtenResultTexts.insert(language)
        return true
    }

    private func patterns(for language: String) -> [String]? {
        let kind: Kind = definition.isSingleTarget ? .singleTarget : .standard
        guard let patterns = Template.of(kind).resultTexts[language],
              patterns.count == 2 * definition.scoring.thresholds.count + 1 else { return nil }
        return patterns
    }

    // MARK: Languages

    public static func isLanguageCode(_ code: String) -> Bool {
        code.wholeMatch(of: /[a-z]{2,3}/) != nil
    }

    /// Adds a language. Names, labels and words start as copies of the
    /// default language, to be translated. The other texts come from the
    /// template when the draft started blank and the template has the
    /// language; otherwise they are copies too.
    @discardableResult
    public mutating func addLanguage(_ code: String) -> Bool {
        let source = definition.defaultLanguage
        guard Self.isLanguageCode(code), definition.texts[code] == nil,
              var texts = definition.texts[source] else { return false }
        let translated = template.flatMap { Template.of($0).definition.texts[code] }
        if let translated {
            let title = texts.title, about = texts.about
            texts = translated
            texts.title = title
            texts.about = about
        }
        definition.texts[code] = texts
        definition.name[code] = definition.name[source]
        for index in definition.categories.indices {
            definition.categories[index].label[code] = definition.categories[index].label[source]
            definition.categories[index].stimuli[code] = definition.categories[index].stimuli[source]
        }
        if translated != nil || writtenResultTexts.contains(source) { writeResultTexts(language: code) }
        return true
    }

    /// Removes a language, unless it is the only one. When the default
    /// language goes, the first of the others takes its place.
    @discardableResult
    public mutating func removeLanguage(_ code: String) -> Bool {
        guard definition.texts[code] != nil, definition.texts.count > 1 else { return false }
        definition.texts[code] = nil
        definition.name[code] = nil
        for index in definition.categories.indices {
            definition.categories[index].label[code] = nil
            definition.categories[index].stimuli[code] = nil
        }
        writtenResultTexts.remove(code)
        if definition.defaultLanguage == code { definition.defaultLanguage = definition.languages[0] }
        return true
    }

    // MARK: Checking and saving

    /// What is still to put right, in the order an editor shows its fields.
    public var issues: [Issue] {
        var issues: [Issue] = []
        let languages = definition.languages
        for language in languages where !Self.isLanguageCode(language) {
            issues.append(.invalidLanguage(language))
        }
        for language in languages {
            let isDefault = language == definition.defaultLanguage
            if Self.isBlank(definition.texts[language]?.title ?? "")
                || (isDefault && Self.isBlank(definition.name[language] ?? "")) {
                issues.append(.noName(language: language))
            }
        }
        if definition.id.wholeMatch(of: /[a-z0-9][a-z0-9-]{0,63}/) == nil {
            issues.append(.invalidID)
        } else if canChangeID, takenIDs.contains(definition.id) {
            issues.append(.idTaken)
        }
        if Self.isBlank(definition.version) { issues.append(.noVersion) }
        for language in languages {
            var owner: [String: Int] = [:]
            for (index, category) in definition.categories.enumerated() {
                if Self.isBlank(category.label[language] ?? "") {
                    issues.append(.noLabel(category: index, language: language))
                }
                let words = category.stimuli[language] ?? []
                if (words.isEmpty && (category.pictures ?? []).isEmpty) || words.contains(where: Self.isBlank) {
                    issues.append(.noWords(category: index, language: language))
                }
                for word in words {
                    if let other = owner[word] {
                        issues.append(other == index
                            ? .repeatedWord(word, category: index, language: language)
                            : .sharedWord(word, categories: [other, index], language: language))
                    }
                    owner[word] = index
                }
            }
            if let texts = definition.texts[language], Self.isBlank(texts.start) || Self.isBlank(texts.continue) {
                issues.append(.noButtonText(language: language))
            }
        }
        return issues
    }

    /// Problems of the definition that `issues` does not describe. An editor
    /// cannot cause them; they would come from the test the draft started from.
    public var otherProblems: [String] {
        issues.isEmpty ? definition.problems().map(\.message) : []
    }

    public var isReady: Bool { issues.isEmpty && otherProblems.isEmpty }

    /// The definition as it will be saved: names, labels and words without
    /// spaces around them.
    public var cleanDefinition: TestDefinition {
        func trim(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
        var clean = definition
        if clean.hasPictures {
            clean.formatVersion = TestDefinition.pictureFormatVersion
        } else {
            // A file of version 1 has no lists of pictures, not even empty ones.
            clean.formatVersion = TestDefinition.supportedFormatVersion
            clean.pictures = nil
            for index in clean.categories.indices { clean.categories[index].pictures = nil }
        }
        clean.version = trim(clean.version)
        clean.license = trim(clean.license)
        clean.name = clean.name.mapValues(trim)
        for index in clean.categories.indices {
            clean.categories[index].label = clean.categories[index].label.mapValues(trim)
            clean.categories[index].stimuli = clean.categories[index].stimuli.mapValues { $0.map(trim) }
        }
        for language in clean.texts.keys {
            clean.texts[language]!.title = trim(clean.texts[language]!.title)
        }
        return clean
    }

    /// The file of the test, ready to be stored or shared.
    public func fileData() throws -> Data { try cleanDefinition.fileData() }

    // MARK: Ids

    static let newTestID = "new-test"

    /// Lowercase letters, digits and hyphens made from a name: "Tè e caffè" gives "te-e-caffe".
    public static func slug(_ text: String, maxLength: Int = 56) -> String {
        let latin = text.applyingTransform(.toLatin, reverse: false) ?? text
        let plain = latin.folding(options: [.diacriticInsensitive, .caseInsensitive, .widthInsensitive],
                                  locale: Locale(identifier: "en_US_POSIX")).lowercased()
        var slug = ""
        var gap = false
        for scalar in plain.unicodeScalars {
            if ("a"..."z").contains(scalar) || ("0"..."9").contains(scalar) {
                if gap, !slug.isEmpty { slug.append("-") }
                slug.unicodeScalars.append(scalar)
                gap = false
            } else {
                gap = true
            }
            if slug.count >= maxLength { break }
        }
        return slug
    }

    /// `wanted`, or `wanted-2`, `wanted-3`… when another test has it.
    private func freeID(_ wanted: String) -> String {
        let base = wanted.isEmpty ? Self.newTestID : wanted
        var id = base
        var number = 2
        while takenIDs.contains(id) {
            id = "\(base)-\(number)"
            number += 1
        }
        return id
    }

    private mutating func renameCategory(at index: Int, after label: String) {
        let category = definition.categories[index]
        var base = Self.slug(label)
        if base.isEmpty {
            // A label that gives no letters or digits: "target-1", "attribute-2".
            let position = definition.categories[...index].filter { $0.role == category.role }.count
            base = "\(category.role.rawValue)-\(position)"
        }
        var id = base
        var number = 2
        while definition.categories.enumerated().contains(where: { $0.offset != index && $0.element.id == id }) {
            id = "\(base)-\(number)"
            number += 1
        }
        guard id != category.id else { return }
        definition.categories[index].id = id
        if definition.reference.target == category.id { definition.reference.target = id }
        if definition.reference.attribute == category.id { definition.reference.attribute = id }
    }

    private static func isBlank(_ text: String) -> Bool {
        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

/// A blank test of one kind, with its texts in the languages of the app, and
/// the patterns its result texts are written from.
struct Template: Decodable, Sendable {
    var definition: TestDefinition
    /// By language: seven texts with `{target}`, `{otherTarget}`,
    /// `{attribute}` and `{otherAttribute}` where the labels go.
    var resultTexts: [String: [String]]

    static func of(_ kind: TestDraft.Kind) -> Template {
        switch kind {
        case .standard: standard
        case .singleTarget: singleTarget
        }
    }

    private static let standard = load("standard")
    private static let singleTarget = load("single-target")

    private static func load(_ name: String) -> Template {
        // The templates ship inside the package and are checked by its tests.
        guard let url = Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Templates"),
              let template = try? JSONDecoder().decode(Template.self, from: Data(contentsOf: url)) else {
            fatalError("The template “\(name)” is missing or unreadable.")
        }
        return template
    }
}
