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

    @Test func aTestWithoutPicturesIsSavedAsVersion1() throws {
        var bundled = try TestDefinition.bundled("gender-career")
        bundled.formatVersion = 2
        let draft = TestDraft(editing: bundled)
        #expect(draft.cleanDefinition.formatVersion == 1, "so that apps that only read version 1 can read it")
        #expect(draft.cleanDefinition.pictures == nil)
    }
}
