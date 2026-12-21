import Foundation
import Testing
@testable import IATCore

@Suite("Test definition")
struct DefinitionTests {
    let definition = try! TestDefinition.bundled("gender-career")

    @Test func bundledGenderCareerDefinitionIsValid() throws {
        try definition.validate()
        #expect(definition.id == "gender-career")
        #expect(definition.languages == ["en", "it"])
        #expect(definition.blocks.map(\.trials) == [20, 20, 20, 40, 20, 20, 40])
        #expect(definition.scoring.pairs == [[3, 6], [4, 7]])
        #expect(definition.reference.target == "male")
        #expect(definition.reference.attribute == "career")
    }

    @Test func textsMatchTheOriginalApp() {
        // The start-screen texts the Gherkin scenarios check in the 1.x app.
        #expect(definition.texts["en"]?.enterParticipantName == "Enter the name of the participant:")
        #expect(definition.texts["en"]?.start == "Start")
        #expect(definition.texts["it"]?.enterParticipantName == "Inserire il nome del partecipante:")
        #expect(definition.texts["it"]?.start == "Inizio")
        #expect(definition.texts["en"]?.interpretation.first == "a strong automatic association of Male with Career and Female with Family.")
    }

    @Test(arguments: [
        (["it-IT"], "it"), (["it"], "it"), (["it_CH", "en"], "it"),
        (["en-GB"], "en"), (["fr-FR", "it-IT"], "it"), (["de-DE"], "en"), ([], "en"),
    ])
    func languageSelection(preferred: [String], expected: String) {
        #expect(definition.language(for: preferred) == expected)
    }

    @Test func rejectsAStimulusInTwoCategories() {
        var broken = definition
        broken.categories[1].stimuli["en"]![0] = broken.categories[0].stimuli["en"]![0]
        #expect(throws: DefinitionError.self) { try broken.validate() }
    }

    @Test func rejectsBlocksThatCannotBeSplitEvenly() {
        var broken = definition
        broken.blocks[2].trials = 22
        #expect(throws: DefinitionError.invalid("block 3: 22 trials can't be split evenly over 4 categories")) {
            try broken.validate()
        }
    }

    @Test func rejectsMissingInstructions() {
        var broken = definition
        broken.texts["it"]!.instructions.removeLast()
        #expect(throws: DefinitionError.self) { try broken.validate() }
    }

    @Test func rejectsAnUnknownFormatVersion() throws {
        var data = try JSONEncoder().encode(definition)
        var json = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        json["formatVersion"] = 99
        data = try JSONSerialization.data(withJSONObject: json)
        #expect(throws: DefinitionError.unsupportedFormat("open-tests/iat-definition", 99)) {
            try TestDefinition.load(from: data)
        }
    }
}
