import Foundation
import Testing
@testable import IATCore

/// A blank draft with everything filled in.
private func filled(_ kind: TestDraft.Kind, language: String = "en", takenIDs: Set<String> = []) -> TestDraft {
    var draft = TestDraft(new: kind, language: language, takenIDs: takenIDs)
    draft.setName("Tea and coffee", language: language)
    let content: [(String, [String])] = kind == .standard
        ? [("Tea", ["Assam", "Sencha"]), ("Coffee", ["Latte", "Mocha"]), ("Good", ["Joy", "Love"]), ("Bad", ["Evil", "Hurt"])]
        : [("Tea", ["Assam", "Sencha"]), ("Good", ["Joy", "Love"]), ("Bad", ["Evil", "Hurt"])]
    for (index, (label, words)) in content.enumerated() {
        draft.setLabel(label, category: index, language: language)
        draft.setWords(words, category: index, language: language)
    }
    return draft
}

@Suite("Writing a test by hand")
struct DraftTests {
    @Test func aBlankTestListsWhatIsMissing() {
        let draft = TestDraft(new: .standard, language: "en")
        #expect(draft.issues == [
            .noName(language: "en"),
            .noLabel(category: 0, language: "en"), .noWords(category: 0, language: "en"),
            .noLabel(category: 1, language: "en"), .noWords(category: 1, language: "en"),
            .noLabel(category: 2, language: "en"), .noWords(category: 2, language: "en"),
            .noLabel(category: 3, language: "en"), .noWords(category: 3, language: "en"),
        ])
        #expect(!draft.isReady)
        #expect(draft.definition.languages == ["en"])
        #expect(draft.definition.defaultLanguage == "en")
        #expect(draft.definition.blocks.map(\.trials) == [20, 20, 20, 40, 20, 20, 40])
    }

    @Test(arguments: TestDraft.Kind.allCases, ["en", "it"])
    func aFilledInTestCanBeSavedAndReadBack(kind: TestDraft.Kind, language: String) throws {
        let draft = filled(kind, language: language)
        #expect(draft.issues == [])
        #expect(draft.otherProblems == [])
        #expect(draft.isReady)

        let file = try draft.fileData()
        let read = try TestImport.read(file, reservedIDs: Set(TestDefinition.bundledIDs))
        #expect(read.definition == draft.cleanDefinition)
        #expect(read.definition.isSingleTarget == (kind == .singleTarget))
        #expect(read.definition.languages == [language])
        #expect(try draft.fileData() == file, "the same draft gives the same bytes")

        // A whole session can be planned and played from it.
        var rng = SeededGenerator(seed: 3)
        let plan = SessionPlan(definition: read.definition, using: &rng)
        #expect(plan.blocks.count == read.definition.blocks.count)
        #expect(plan.blocks.allSatisfy { !$0.instructions.isEmpty })
    }

    @Test func theIdentifierFollowsTheNameUntilSomeoneTypesOne() {
        var draft = TestDraft(new: .standard, language: "en", takenIDs: ["tea-and-coffee", "gender-career"])
        #expect(draft.definition.id == "new-test")
        draft.setName("Tea and coffee", language: "en")
        #expect(draft.definition.id == "tea-and-coffee-2", "the plain id belongs to another test")
        #expect(draft.definition.texts["en"]?.title == "Tea and coffee")
        draft.setName("Tè & caffè, prova 2", language: "en")
        #expect(draft.definition.id == "te-caffe-prova-2")

        draft.setID("my-study")
        draft.setName("Something else", language: "en")
        #expect(draft.definition.id == "my-study")

        draft.setID("Gender Career")
        #expect(draft.issues.contains(.invalidID))
        draft.setID("gender-career")
        #expect(draft.issues.contains(.idTaken))
    }

    @Test func aCategoryIdentifierFollowsItsLabel() {
        var draft = filled(.standard)
        #expect(draft.definition.categories.map(\.id) == ["tea", "coffee", "good", "bad"])
        #expect(draft.definition.reference.target == "tea")
        #expect(draft.definition.reference.attribute == "good")

        draft.setLabel("Green tea", category: 0, language: "en")
        #expect(draft.definition.categories[0].id == "green-tea")
        #expect(draft.definition.reference.target == "green-tea", "the reference follows")

        draft.setLabel("Good", category: 3, language: "en")
        #expect(draft.definition.categories[3].id == "good-2", "ids stay different")
        draft.setLabel("茶", category: 0, language: "en")
        #expect(draft.definition.categories[0].id == "cha")
        draft.setLabel("★", category: 1, language: "en")
        #expect(draft.definition.categories[1].id == "target-2", "a label without letters falls back to the role")
        #expect(Set(draft.definition.categories.map(\.id)).count == 4)
    }

    @Test func resultTextsAreWrittenFromTheLabelsUntilOneIsEdited() {
        var draft = filled(.standard)
        #expect(draft.definition.texts["en"]?.interpretation == [
            "a strong automatic association of Tea with Good and Coffee with Bad.",
            "a moderate automatic association of Tea with Good and Coffee with Bad.",
            "a slight automatic association of Tea with Good and Coffee with Bad.",
            "little or no automatic association of Tea and Coffee with Good or Bad.",
            "a slight automatic association of Tea with Bad and Coffee with Good.",
            "a moderate automatic association of Tea with Bad and Coffee with Good.",
            "a strong automatic association of Tea with Bad and Coffee with Good.",
        ])
        draft.setReference(target: "coffee", attribute: "good")
        #expect(draft.definition.texts["en"]?.interpretation[0] == "a strong automatic association of Coffee with Good and Tea with Bad.")

        draft.setResultText("my own words", band: 0, language: "en")
        draft.setLabel("Green tea", category: 0, language: "en")
        #expect(draft.definition.texts["en"]?.interpretation[0] == "my own words")
        #expect(draft.definition.texts["en"]?.interpretation[1].contains("Green tea") == false)

        #expect(draft.canWriteResultTexts(language: "en"))
        let done1 = draft.writeResultTexts(language: "en")
        #expect(done1)
        #expect(draft.definition.texts["en"]?.interpretation[1] == "a moderate automatic association of Coffee with Good and Green tea with Bad.")
    }

    @Test func aSingleTargetTestWritesItsOwnResultTexts() {
        let draft = filled(.singleTarget, language: "it")
        #expect(draft.definition.texts["it"]?.interpretation.first == "una forte associazione automatica tra Tea e Good.")
        #expect(draft.definition.texts["it"]?.interpretation[3] == "poca o nessuna differenza tra l'associazione di Tea con Good e con Bad.")
        #expect(draft.definition.texts["it"]?.interpretation.last == "una forte associazione automatica tra Tea e Bad.")
        #expect(draft.definition.texts["it"]?.instructions.count == 5)
        #expect(draft.definition.texts["it"]?.start == "Inizio")
    }

    @Test func wordListsCanBeTypedOrPasted() {
        #expect(TestDraft.words(in: "Joy, Love ,Peace") == ["Joy", "Love", "Peace"])
        #expect(TestDraft.words(in: "Joy\nLove\r\n\n  Peace  \n") == ["Joy", "Love", "Peace"])
        #expect(TestDraft.words(in: "ice cream; hot tea") == ["ice cream", "hot tea"])
        #expect(TestDraft.words(in: " \n , ") == [])
    }

    @Test func repeatedAndSharedWordsAreReported() {
        var draft = filled(.standard)
        draft.setWords(["Assam", "Joy", "Assam"], category: 0, language: "en")
        #expect(draft.issues == [
            .repeatedWord("Assam", category: 0, language: "en"),
            .sharedWord("Joy", categories: [0, 2], language: "en"),
        ])
        #expect(!draft.definition.problems().isEmpty)
        draft.setWords([], category: 0, language: "en")
        #expect(draft.issues == [.noWords(category: 0, language: "en")])
    }

    @Test func aCopyIsANewTestReadyToChange() throws {
        let source = try TestDefinition.bundled("flowers-insects")
        let taken = Set(TestDefinition.bundledIDs)
        var draft = TestDraft(copyOf: source, takenIDs: taken)
        #expect(draft.isReady)
        #expect(draft.definition.id == "flowers-insects-iat-copy")
        #expect(draft.definition.name == ["en": "Flowers – Insects IAT (copy)", "it": "IAT Fiori – Insetti (copy)"])
        #expect(draft.definition.version == "1.0.0")
        #expect(draft.definition.sources.last == "Based on “Flowers – Insects IAT” (flowers-insects, version \(source.version)).")
        #expect(draft.definition.blocks == source.blocks)
        #expect(draft.definition.scoring == source.scoring)
        #expect(draft.definition.texts == source.texts, "nothing the participant reads has changed yet")

        // The texts of a copy are someone's words: they are not rewritten...
        draft.setLabel("Trees", category: 0, language: "en")
        #expect(draft.definition.categories[0].id == "trees")
        #expect(draft.definition.reference.target == "trees")
        #expect(draft.definition.texts["en"]?.interpretation == source.texts["en"]?.interpretation)
        // ...until the researcher asks.
        draft.writeResultTexts(language: "en")
        #expect(draft.definition.texts["en"]?.interpretation[0] == "a strong automatic association of Trees with Good and Insects with Bad.")
        // A label in another language does not touch the id.
        draft.setLabel("Alberi", category: 0, language: "it")
        #expect(draft.definition.categories[0].id == "trees")

        _ = try TestImport.read(draft.fileData(), reservedIDs: taken)
    }

    @Test func aSecondCopyGetsAnotherIdentifier() throws {
        let source = try TestDefinition.bundled("gender-career")
        let draft = TestDraft(copyOf: source, copySuffix: "(copia)", takenIDs: ["gender-career-iat-copia"])
        #expect(draft.definition.id == "gender-career-iat-copia-2")
    }

    @Test func anExistingTestKeepsItsIdentifier() throws {
        var draft = TestDraft(editing: try TestDefinition.bundled("gender-career"))
        #expect(!draft.canChangeID)
        draft.setName("Another name", language: "en")
        draft.setID("another-id")
        #expect(draft.definition.id == "gender-career")
        #expect(draft.definition.name["en"] == "Another name")
        #expect(draft.isReady)
    }

    @Test func aLanguageCanBeAddedAndRemoved() {
        var draft = filled(.standard)
        let done2 = draft.addLanguage("Italian")
        #expect(!done2)
        let done3 = draft.addLanguage("en")
        #expect(!done3)
        let done4 = draft.addLanguage("it")
        #expect(done4)
        #expect(draft.definition.languages == ["en", "it"])
        // Names and words wait to be translated; the fixed texts are the template's.
        #expect(draft.definition.name["it"] == "Tea and coffee")
        #expect(draft.definition.categories[0].stimuli["it"] == ["Assam", "Sencha"])
        #expect(draft.definition.texts["it"]?.continue == "Continua")
        #expect(draft.definition.texts["it"]?.title == "Tea and coffee")
        #expect(draft.definition.texts["it"]?.interpretation[0] == "una forte associazione automatica tra Tea e Good e tra Coffee e Bad.")
        #expect(draft.isReady)

        draft.setLabel("Tè", category: 0, language: "it")
        #expect(draft.definition.categories[0].id == "tea", "only the default language names the category")
        #expect(draft.definition.texts["it"]?.interpretation[0].contains("Tè") == true)

        // A language without a template starts as a copy of the default one.
        let done5 = draft.addLanguage("fr")
        #expect(done5)
        #expect(draft.definition.texts["fr"]?.continue == "Continue")

        let done6 = draft.removeLanguage("en")
        #expect(done6)
        #expect(draft.definition.defaultLanguage == "fr")
        let done7 = draft.removeLanguage("fr")
        #expect(done7)
        let done8 = draft.removeLanguage("it")
        #expect(!done8, "the last language stays")
        #expect(draft.definition.languages == ["it"])
        #expect(draft.definition.categories.allSatisfy { Array($0.label.keys) == ["it"] && Array($0.stimuli.keys) == ["it"] })
        #expect(draft.isReady)
    }

    @Test func spacesAroundNamesAndWordsAreNotSaved() throws {
        var draft = filled(.standard)
        draft.setName("  Tea and coffee ", language: "en")
        draft.setLabel(" Tea ", category: 0, language: "en")
        draft.setAbout("   ", language: "en")
        let saved = try TestImport.read(draft.fileData()).definition
        #expect(saved.name["en"] == "Tea and coffee")
        #expect(saved.texts["en"]?.title == "Tea and coffee")
        #expect(saved.categories[0].label["en"] == "Tea")
        #expect(saved.texts["en"]?.about == nil)
    }

    /// Whatever is done to a draft, it says it is ready exactly when the
    /// definition passes the checks an imported file goes through.
    @Test func readyMeansTheFileWouldBeAccepted() throws {
        var rng = SeededGenerator(seed: 99)
        let labels = ["Tea", "Coffee", "Good", "Bad", "", "  ", "Good"]
        let lists: [[String]] = [["a", "b"], ["c"], [], ["a"], ["d", "d"], ["e", " "], ["f", "g"], ["h"]]
        for round in 0..<300 {
            var draft = round % 3 == 0 ? TestDraft(new: .singleTarget, language: "en") : filled(.standard)
            for _ in 0..<Int.random(in: 0...6, using: &rng) {
                let category = Int.random(in: 0..<draft.definition.categories.count, using: &rng)
                switch Int.random(in: 0..<7, using: &rng) {
                case 0: draft.setLabel(labels.randomElement(using: &rng)!, category: category, language: "en")
                case 1: draft.setWords(lists.randomElement(using: &rng)!, category: category, language: "en")
                case 2: draft.setName(["", "A name", " "].randomElement(using: &rng)!, language: "en")
                case 3: draft.setID(["ok-id", "Not OK", ""].randomElement(using: &rng)!)
                case 4: draft.setVersion(["2.0", ""].randomElement(using: &rng)!)
                case 5: draft.setText(["Go", ""].randomElement(using: &rng)!, for: \.start, language: "en")
                default: draft.addLanguage("it")
                }
            }
            let accepted = draft.cleanDefinition.problems().isEmpty
            #expect(draft.isReady == accepted, "round \(round): \(draft.issues) \(draft.cleanDefinition.problems())")
        }
    }

    @Test func aShortenedTestShowsEachCategoryOnce() throws {
        #expect(try TestDefinition.bundled("gender-career").shortened().blocks.map(\.trials) == [2, 2, 4, 4, 2, 4, 4])
        #expect(filled(.singleTarget).definition.shortened().blocks.map(\.trials) == [2, 3, 3, 3, 3])
        #expect(filled(.singleTarget).definition.shortened().problems() == [])
    }
}

@Suite("Templates")
struct TemplateTests {
    @Test(arguments: TestDraft.Kind.allCases)
    func everyLanguageOfATemplateIsComplete(kind: TestDraft.Kind) {
        let template = Template.of(kind)
        #expect(template.definition.languages == ["en", "it"])
        #expect(Set(template.resultTexts.keys) == ["en", "it"])
        for (language, texts) in template.definition.texts {
            #expect(texts.instructions.count == template.definition.blocks.count, "\(language)")
            #expect(texts.instructions.allSatisfy { !$0.isEmpty })
            #expect(template.resultTexts[language]?.count == 7)
            #expect(!texts.start.isEmpty && !texts.continue.isEmpty && !texts.notValid.isEmpty)
        }
        #expect(template.definition.isSingleTarget == (kind == .singleTarget))
    }

    @Test func templatesAreNotListedAsTests() {
        #expect(TestDefinition.bundledIDs == ["flowers-insects", "gender-career", "gender-science"])
    }

    @Test func theSingleTargetTemplateHasTheStructureOfTheExample() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let example = try TestImport.read(Data(contentsOf: root.appending(path: "examples/coffee-single-target.json"))).definition
        let template = Template.of(.singleTarget).definition
        #expect(template.blocks == example.blocks)
        #expect(template.scoring == example.scoring)
        #expect(template.counterbalancing == example.counterbalancing)

        let standard = Template.of(.standard).definition
        let bundled = try TestDefinition.bundled("gender-career")
        #expect(standard.blocks == bundled.blocks)
        #expect(standard.scoring == bundled.scoring)
        #expect(standard.counterbalancing == bundled.counterbalancing)
    }

    /// A language that is removed takes with it the note that its result
    /// texts are written from the labels: added again, it starts afresh.
    @Test func aLanguageAddedAgainDoesNotRememberItsResultTexts() throws {
        var draft = TestDraft(copyOf: try TestDefinition.bundled("gender-career"))
        let written = draft.writeResultTexts(language: "it")
        #expect(written)
        let removed = draft.removeLanguage("it")
        #expect(removed)
        let added = draft.addLanguage("it")
        #expect(added)
        let english = try #require(draft.definition.texts["en"]).interpretation
        #expect(draft.definition.texts["it"]?.interpretation == english, "a copy of the default language")

        draft.setLabel("Uomo", category: 0, language: "it")
        #expect(draft.definition.texts["it"]?.interpretation == english, "a label does not write them again")
    }

}
