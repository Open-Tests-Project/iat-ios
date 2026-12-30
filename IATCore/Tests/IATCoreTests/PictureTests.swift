import Foundation
import Testing
@testable import IATCore

/// Pictures as stimuli: a test file of version 2 holds them, and a category
/// lists them by name next to its words.
@Suite("Pictures")
struct PictureTests {
    static func exampleData() throws -> Data {
        let root = URL(fileURLWithPath: #filePath)   // …/IATCore/Tests/IATCoreTests/PictureTests.swift
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        return try Data(contentsOf: root.appending(path: "examples/shapes-pictures.json"))
    }

    static func example() throws -> TestDefinition { try TestDefinition.load(from: exampleData()) }

    /// The smallest file that starts as a PNG does, padded to a length.
    static func png(bytes count: Int = 16) -> Data {
        Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]) + Data(repeating: 0, count: count - 8)
    }

    /// The problems of a definition, as their codes with the picture, the
    /// category and the language each names.
    static func codes(_ definition: TestDefinition, canShow: ((Data) -> Bool)? = nil) -> [String] {
        definition.problems(canShow: canShow).map { problem in
            ([problem.code.rawValue] + [problem.picture, problem.category, problem.categories?.joined(separator: "+"),
                                         problem.language].compactMap { $0 }).joined(separator: " ")
        }
    }

    // MARK: Reading

    @Test func theExampleIsATestWithPictures() throws {
        let test = try TestImport.read(Self.exampleData()).definition
        #expect(test.formatVersion == 2)
        #expect(test.hasPictures)
        #expect(test.pictures?.count == 10)
        let round = try #require(test.category("round"))
        #expect(round.stimuli["en"] == [])
        #expect(test.stimuli(of: round, in: "en") == ["circle", "oval", "ring", "cloud", "pill"])
        #expect(test.stimuli(of: try #require(test.category("good")), in: "it").first == "Risata")
        #expect(test.picture(named: "ring")?.type == "image/png")
        #expect(test.picture(named: "Laughter") == nil)
        #expect(test.picture(named: "star")?.description == ["en": "A star with five points", "it": "Una stella a cinque punte"])
        for (name, picture) in try #require(test.pictures) {
            let bytes = try #require(picture.bytes, "\(name)")
            #expect(TestDefinition.Picture.type(of: bytes) == "image/png", "\(name)")
        }
    }

    @Test func aSessionShowsPicturesByTheirNames() throws {
        let test = try Self.example()
        var rng = SystemRandomNumberGenerator()
        let plan = SessionPlan(definition: test, language: "it", using: &rng)
        let shapes = Set(try #require(test.pictures).keys)
        for block in plan.blocks {
            for trial in block.trials {
                #expect(shapes.contains(trial.stimulus) == (trial.role == .target), "\(trial.stimulus)")
            }
        }
        // A block of 20 trials with two categories of five pictures shows each picture twice.
        let first = plan.blocks[0].trials.map(\.stimulus)
        #expect(Dictionary(grouping: first, by: { $0 }).values.allSatisfy { $0.count == 2 })
        #expect(Set(first) == shapes)
    }

    @Test func aFileOfVersion2NeedsNoPictures() throws {
        var test = try TestDefinition.bundled("gender-career")
        test.formatVersion = 2
        #expect(test.problems() == [])
        let read = try TestImport.read(try test.fileData())
        #expect(read.definition.formatVersion == 2)
        #expect(!read.definition.hasPictures)
    }

    @Test func aFileOfVersion1HasNoPictures() throws {
        var test = try Self.example()
        test.formatVersion = 1
        #expect(Self.codes(test) == ["picturesNeedVersion2"])

        // An empty list is still a list of pictures.
        var bundled = try TestDefinition.bundled("gender-career")
        bundled.categories[0].pictures = []
        #expect(Self.codes(bundled) == ["picturesNeedVersion2"])
    }

    @Test func aStudyFileMayHoldATestWithPictures() throws {
        let study = StudyFile(definition: try Self.example(), settings: StudySettings(name: "Shapes, pilot"))
        let read = try TestImport.read(try study.fileData())
        #expect(read.definition.pictures?.count == 10)
        #expect(read.study?.name == "Shapes, pilot")
    }

    @Test func aFileMayBeTenMegabytes() {
        #expect(TestImport.maxFileBytes == 10_485_760)
    }

    // MARK: What is wrong with pictures

    @Test func aPictureIsBase64OfAPNGOrAJPEG() throws {
        let good = Self.png().base64EncodedString()
        func problems(type: String = "image/png", data: String) throws -> [String] {
            var test = try Self.example()
            test.pictures?["ring"] = .init(type: type, data: data)
            return Self.codes(test)
        }
        #expect(try problems(data: good) == [])
        #expect(try problems(type: "image/jpeg", data: Data([0xFF, 0xD8, 0xFF, 0xE0]).base64EncodedString()) == [])
        #expect(try problems(type: "image/jpeg", data: good) == ["invalidPicture ring"], "the bytes are a PNG")
        #expect(try problems(type: "image/gif", data: good) == ["invalidPicture ring"])
        #expect(try problems(data: "") == ["invalidPicture ring"])
        #expect(try problems(data: Data("GIF89a".utf8).base64EncodedString()) == ["invalidPicture ring"])
        // Base64 by the rule on the text: no missing padding, no line breaks, no other alphabet.
        #expect(good.hasSuffix("="))
        #expect(try problems(data: String(good.dropLast())) == ["invalidPicture ring"])
        #expect(try problems(data: good.prefix(8) + "\n" + good.dropFirst(8)) == ["invalidPicture ring"])
        #expect(try problems(data: good.replacingOccurrences(of: "/", with: "_")) == ["invalidPicture ring"]
                || !good.contains("/"))
        #expect(try problems(data: " " + good) == ["invalidPicture ring"])
    }

    @Test func aPictureMayBeOneMegabyte() throws {
        var test = try Self.example()
        test.pictures?["ring"] = .init(type: "image/png", data: Self.png(bytes: 1_048_576).base64EncodedString())
        #expect(Self.codes(test) == [])
        test.pictures?["ring"] = .init(type: "image/png", data: Self.png(bytes: 1_048_577).base64EncodedString())
        #expect(Self.codes(test) == ["pictureTooLarge ring"])
    }

    @Test func aPictureHasAPlainName() throws {
        var test = try Self.example()
        let star = test.pictures?["star"]
        test.pictures?["Big Star"] = star
        test.pictures?["star"] = nil
        test.categories[1].pictures = ["triangle", "diamond", "Big Star", "cross", "bolt"]
        #expect(Self.codes(test) == ["invalidPictureName Big Star"])
    }

    @Test func everyPictureListedIsThereAndEveryPictureIsListed() throws {
        var test = try Self.example()
        test.categories[0].pictures?.append("square")
        #expect(Self.codes(test) == ["unknownPicture square round"])

        test = try Self.example()
        test.categories[0].pictures?.removeLast()
        #expect(Self.codes(test) == ["unusedPicture pill"])
    }

    @Test func aPictureIsListedOnce() throws {
        var test = try Self.example()
        test.categories[0].pictures?.append("ring")
        #expect(Self.codes(test) == ["repeatedPicture ring round"])

        test = try Self.example()
        test.categories[1].pictures?.append("ring")
        #expect(Self.codes(test) == ["sharedPicture ring round+angular"])
    }

    @Test func aPictureIsNotNamedAsAWord() throws {
        var test = try Self.example()
        test.categories[2].stimuli["it"]?.append("ring")
        #expect(Self.codes(test) == ["pictureNamedAsWord ring"])
        // Compared as two words are: exactly.
        test.categories[2].stimuli["it"]?.removeLast()
        test.categories[2].stimuli["it"]?.append("Ring")
        #expect(Self.codes(test) == [])
    }

    @Test func aDescriptionHasALanguageCode() throws {
        var test = try Self.example()
        test.pictures?["ring"]?.description = ["fr": "Un anneau", "English": "A ring"]
        #expect(Self.codes(test) == ["invalidLanguage ring English"])
    }

    @Test func aCategoryNeedsWordsOrPictures() throws {
        var test = try Self.example()
        #expect(test.categories[0].stimuli == ["en": [], "it": []])
        let unused = try #require(test.categories[0].pictures)
        test.categories[0].pictures = nil
        #expect(Set(Self.codes(test)) == Set(["noStimuli round en", "noStimuli round it"] + unused.map { "unusedPicture \($0)" }))

        // Words and pictures together make one list.
        test = try Self.example()
        test.categories[0].stimuli["en"] = ["Ball", "Wheel"]
        #expect(test.problems() == [])
        #expect(test.stimuli(of: test.categories[0], in: "en") == ["Ball", "Wheel", "circle", "oval", "ring", "cloud", "pill"])
        #expect(test.stimuli(of: test.categories[0], in: "it").count == 5)
    }

    @Test func aPictureTheDeviceCannotDrawIsRefused() throws {
        let test = try Self.example()
        let ring = try #require(test.pictures?["ring"]?.bytes)
        #expect(Self.codes(test, canShow: { _ in true }) == [])
        #expect(Self.codes(test, canShow: { $0 != ring }) == ["unreadablePicture ring"])

        let data = try Self.exampleData()
        #expect(throws: ImportError.self) { try TestImport.read(data, canShow: { $0 != ring }) }
        _ = try TestImport.read(data, canShow: { _ in true })

        // Not asked about a picture that already breaks the rules of the format.
        var broken = test
        broken.pictures?["ring"] = .init(type: "image/png", data: "")
        #expect(Self.codes(broken, canShow: { _ in false }).filter { $0.hasSuffix("ring") } == ["invalidPicture ring"])
    }

    @Test func aPictureIsMadeFromAFile() throws {
        let picture = try #require(TestDefinition.Picture(file: Self.png(), description: ["en": "Nothing"]))
        #expect(picture.type == "image/png")
        #expect(picture.bytes == Self.png())
        #expect(TestDefinition.Picture(file: Data([0xFF, 0xD8, 0xFF, 0xDB]))?.type == "image/jpeg")
        #expect(TestDefinition.Picture(file: Data("GIF89a".utf8)) == nil)
        #expect(TestDefinition.Picture(file: Data()) == nil)
    }

    // MARK: Editing

    @Test func aCopyAndAnEditedTestKeepTheirPictures() throws {
        let test = try Self.example()
        let copy = TestDraft(copyOf: test)
        #expect(copy.issues == [], "a category of pictures needs no words")
        #expect(copy.isReady)
        let saved = try TestImport.read(try copy.fileData()).definition
        #expect(saved.formatVersion == 2)
        #expect(saved.pictures == test.pictures)
        #expect(saved.categories.map(\.pictures) == test.categories.map(\.pictures))

        var edited = TestDraft(editing: test)
        edited.setLabel("Curved", category: 0, language: "en")
        #expect(edited.isReady)
        #expect(try TestImport.read(try edited.fileData()).definition.pictures == test.pictures)
    }

    /// A test of version 2 may have its lists of pictures and nothing in them.
    @Test func emptyListsOfPicturesAreNotSaved() throws {
        var test = try TestDefinition.bundled("gender-career")
        test.formatVersion = 2
        test.pictures = [:]
        for index in test.categories.indices { test.categories[index].pictures = [] }
        #expect(test.problems().isEmpty)

        let draft = TestDraft(editing: test)
        #expect(draft.isReady)
        let saved = draft.cleanDefinition
        #expect(saved.formatVersion == 1)
        #expect(saved.pictures == nil)
        #expect(saved.categories.allSatisfy { $0.pictures == nil })
        #expect(saved.problems().isEmpty)
        let file = try JSONEncoder().encode(saved)
        #expect(throws: Never.self) { try TestImport.read(file, reservedIDs: []) }
    }

    // MARK: Adding, naming and removing in an editor

    /// A blank test with names, labels and words, to add pictures to.
    static func written() -> TestDraft {
        var draft = TestDraft(new: .standard, language: "en")
        draft.setName("Fruit and tools", language: "en")
        for (index, (label, words)) in [("Fruit", ["Pear"]), ("Tools", ["Saw"]), ("Good", ["Joy"]), ("Bad", ["Evil"])].enumerated() {
            draft.setLabel(label, category: index, language: "en")
            draft.setWords(words, category: index, language: "en")
        }
        return draft
    }

    @Test func aPictureIsAddedToACategoryUnderAFreeName() throws {
        var draft = Self.written()
        let result1 = draft.addPicture(file: Self.png(), named: "Red Apple.PNG", category: 0)
        #expect(result1 == "red-apple-png")
        let result2 = draft.addPicture(file: Self.png(bytes: 20), named: "apple", category: 0)
        #expect(result2 == "apple")
        let result3 = draft.addPicture(file: Self.png(bytes: 24), named: "Apple", category: 1)
        #expect(result3 == "apple-2")
        let result4 = draft.addPicture(file: Self.png(), named: "IMG_0042", category: 1)
        #expect(result4 == "img-0042")
        let result5 = draft.addPicture(file: Self.png(), named: "", category: 1)
        #expect(result5 == "picture")
        let result6 = draft.addPicture(file: Self.png(), named: "¿?", category: 1)
        #expect(result6 == "picture-2")
        let result7 = draft.addPicture(file: Self.png(), named: "pear", category: 0)
        #expect(result7 == "pear", "“Pear” is a word, “pear” is not")
        let result8 = draft.addPicture(file: Self.png(), named: "Joy", category: 2)
        #expect(result8 == "joy")
        draft.setWords(["saw"], category: 1, language: "en")
        let result9 = draft.addPicture(file: Self.png(), named: "saw", category: 1)
        #expect(result9 == "saw-2", "a picture is not named as a word")

        #expect(draft.definition.categories[0].pictures == ["red-apple-png", "apple", "pear"])
        #expect(draft.definition.categories[1].pictures == ["apple-2", "img-0042", "picture", "picture-2", "saw-2"])
        #expect(draft.definition.categories[3].pictures == nil)
        #expect(draft.definition.pictures?["apple-2"]?.bytes == Self.png(bytes: 24))
        #expect(draft.definition.pictures?["apple"]?.description == nil)
        #expect(draft.issues == [])
        #expect(draft.isReady, "\(draft.otherProblems)")

        let saved = try TestImport.read(try draft.fileData()).definition
        #expect(saved.formatVersion == 2)
        #expect(saved.pictures?.count == 9)
        #expect(saved.categories[1].pictures == ["apple-2", "img-0042", "picture", "picture-2", "saw-2"])
    }

    @Test func aCategoryWithAPictureNeedsNoWords() {
        var draft = Self.written()
        draft.setWords([], category: 0, language: "en")
        #expect(draft.issues == [.noWords(category: 0, language: "en")])
        let name = draft.addPicture(file: Self.png(), named: "apple", category: 0)
        #expect(draft.issues == [])
        let result10 = draft.removePicture(name ?? "")
        #expect(result10)
        #expect(draft.issues == [.noWords(category: 0, language: "en")])
    }

    @Test func whatIsNotAPictureOrIsTooLargeIsNotAdded() {
        var draft = Self.written()
        let before = draft
        #expect(draft.pictureRefusal(for: Data("GIF89a".utf8)) == .notAPicture)
        #expect(draft.pictureRefusal(for: Data()) == .notAPicture)
        #expect(draft.pictureRefusal(for: Self.png(bytes: 1_048_577)) == .pictureTooLarge)
        #expect(draft.pictureRefusal(for: Self.png(bytes: 1_048_576)) == nil)
        let result11 = draft.addPicture(file: Data("GIF89a".utf8), named: "a", category: 0)
        #expect(result11 == nil)
        let result12 = draft.addPicture(file: Self.png(bytes: 1_048_577), named: "a", category: 0)
        #expect(result12 == nil)
        let result13 = draft.addPicture(file: Self.png(), named: "a", category: 4)
        #expect(result13 == nil, "there is no fifth category")
        let result14 = draft.addPicture(file: Self.png(), named: "a", category: -1)
        #expect(result14 == nil)
        #expect(draft == before)
    }

    @Test func thePicturesOfATestWeighSixMegabytesAtMost() throws {
        var draft = Self.written()
        for number in 1...6 {
            let result15 = draft.addPicture(file: Self.png(bytes: 1_048_576), named: "p\(number)", category: number % 2)
            #expect(result15 != nil)
        }
        #expect(draft.pictureRefusal(for: Self.png(bytes: 8)) == .tooManyPictures)
        let result16 = draft.addPicture(file: Self.png(), named: "one-more", category: 0)
        #expect(result16 == nil)
        #expect(draft.isReady)
        let file = try draft.fileData()
        #expect(file.count < TestImport.maxFileBytes, "a test the editor makes can be imported again")
        #expect(throws: Never.self) { try TestImport.read(file) }
        let result17 = draft.removePicture("p3")
        #expect(result17)
        #expect(draft.pictureRefusal(for: Self.png(bytes: 1_048_576)) == nil)
    }

    @Test func aPictureIsRemoved() {
        var draft = TestDraft(copyOf: try! Self.example())
        let result18 = draft.removePicture("ring")
        #expect(result18)
        #expect(draft.definition.categories[0].pictures == ["circle", "oval", "cloud", "pill"])
        #expect(draft.definition.pictures?["ring"] == nil)
        #expect(draft.definition.pictures?.count == 9)
        let result19 = draft.removePicture("ring")
        #expect(!result19)
        let result20 = draft.removePicture("Laughter")
        #expect(!result20, "a word is not a picture")
        #expect(draft.isReady)
    }

    @Test func aTestWhoseLastPictureIsRemovedIsSavedAsVersion1() throws {
        var draft = Self.written()
        let result21 = draft.addPicture(file: Self.png(), named: "apple", category: 0)
        let name = try #require(result21)
        #expect(draft.cleanDefinition.formatVersion == 2)
        let result22 = draft.removePicture(name)
        #expect(result22)
        #expect(draft.isReady, "\(draft.otherProblems)")
        let saved = draft.cleanDefinition
        #expect(saved.formatVersion == 1)
        #expect(saved.pictures == nil)
        #expect(saved.categories.allSatisfy { $0.pictures == nil })
    }

    @Test func aPictureIsRenamedWhereItIsListed() throws {
        var draft = TestDraft(copyOf: try Self.example())
        let ring = try #require(draft.definition.pictures?["ring"])
        let result23 = draft.renamePicture("ring", to: "Blue Ring")
        #expect(result23 == "blue-ring")
        #expect(draft.definition.categories[0].pictures == ["circle", "oval", "blue-ring", "cloud", "pill"])
        #expect(draft.definition.pictures?["blue-ring"] == ring)
        #expect(draft.definition.pictures?["ring"] == nil)
        let result24 = draft.renamePicture("blue-ring", to: "blue-ring")
        #expect(result24 == "blue-ring", "the name it has")
        #expect(draft.isReady)

        let before = draft
        let result25 = draft.renamePicture("ring", to: "hoop")
        #expect(result25 == nil, "there is no such picture any more")
        let result26 = draft.renamePicture("blue-ring", to: "oval")
        #expect(result26 == nil, "another picture's name")
        let result27 = draft.renamePicture("blue-ring", to: "  ")
        #expect(result27 == nil)
        let result28 = draft.renamePicture("blue-ring", to: "¿?")
        #expect(result28 == nil)
        draft.setWords(["hoop"], category: 2, language: "it")
        let withWord = draft
        let result29 = draft.renamePicture("blue-ring", to: "Hoop")
        #expect(result29 == nil, "a word of the test, in any language")
        #expect(draft == withWord)
        #expect(before.definition.pictures == draft.definition.pictures)
    }

    @Test func aWordTypedAfterwardsMayNotBeAPicturesName() {
        var draft = TestDraft(copyOf: try! Self.example())
        draft.setWords(["star", "Joy"], category: 2, language: "en")
        #expect(draft.issues == [.pictureNamedAsWord("star")])
        #expect(!draft.isReady)
        let result30 = draft.renamePicture("star", to: "five points")
        #expect(result30 == "five-points")
        #expect(draft.issues == [])
        #expect(draft.isReady)
    }

    @Test func aPictureIsDescribedInTheLanguagesOfTheTest() throws {
        var draft = Self.written()
        let result31 = draft.addPicture(file: Self.png(), named: "apple", category: 0)
        let name = try #require(result31)
        draft.setPictureDescription("A red apple ", picture: name, language: "en")
        #expect(draft.definition.pictures?[name]?.description == ["en": "A red apple "])
        #expect(draft.cleanDefinition.pictures?[name]?.description == ["en": "A red apple"], "saved without the spaces around it")
        draft.setPictureDescription("Una mela", picture: name, language: "it")
        draft.setPictureDescription("An apple", picture: "pear", language: "en")
        #expect(draft.definition.pictures?[name]?.description == ["en": "A red apple "], "the test has no Italian, and no such picture")

        let result32 = draft.addLanguage("it")
        #expect(result32)
        draft.setPictureDescription("Una mela rossa", picture: name, language: "it")
        #expect(draft.definition.pictures?[name]?.description == ["en": "A red apple ", "it": "Una mela rossa"])
        let result33 = draft.removeLanguage("it")
        #expect(result33)
        #expect(draft.definition.pictures?[name]?.description == ["en": "A red apple "], "a language goes with its descriptions")

        draft.setPictureDescription("  ", picture: name, language: "en")
        #expect(draft.definition.pictures?[name]?.description == nil)
        draft.setPictureDescription(" x", picture: name, language: "en")
        draft.setPictureDescription("", picture: name, language: "en")
        #expect(draft.definition.pictures?[name]?.description == nil)
    }

    /// The editor asks whether a test is ready at every letter typed. In an
    /// optimised build this takes about 10 ms on a Mac; the bound is for the
    /// build the tests run in, which is some fifteen times slower. The
    /// fastest of five checks is held to it, not their average: on a Mac that
    /// other jobs share, as GitHub's are, the fastest is the one least
    /// disturbed, and a check that has really become slow is slow every time.
    @Test func aTestFullOfPicturesIsCheckedQuickly() {
        var draft = Self.written()
        for number in 1...6 { draft.addPicture(file: Self.png(bytes: 1_048_576), named: "p\(number)", category: number % 2) }
        let clock = ContinuousClock()
        let times = (0..<5).map { _ in clock.measure { _ = draft.isReady } }
        #expect(times.min()! < .milliseconds(600), "\(times)")
    }

    @Test func aTestWithoutPicturesIsSavedAsVersion1() throws {
        var bundled = try TestDefinition.bundled("gender-career")
        bundled.formatVersion = 2
        let draft = TestDraft(editing: bundled)
        #expect(draft.cleanDefinition.formatVersion == 1, "so that apps that only read version 1 can read it")
        #expect(draft.cleanDefinition.pictures == nil)
    }
}
