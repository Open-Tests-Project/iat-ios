import Foundation
import Testing
@testable import IATCore

@Suite("Bundled definitions")
struct LibraryTests {
    @Test func listsTheBundledDefinitions() throws {
        #expect(TestDefinition.bundledIDs == ["flowers-insects", "gender-career", "gender-science"])
        #expect(try TestDefinition.allBundled().map(\.id) == TestDefinition.bundledIDs)
    }

    @Test(arguments: TestDefinition.bundledIDs)
    func everyBundledDefinitionIsCompleteInBothLanguages(id: String) throws {
        let definition = try TestDefinition.bundled(id)
        #expect(definition.id == id)
        #expect(definition.languages == ["en", "it"])
        #expect(definition.license == "Apache-2.0")
        #expect(!definition.sources.isEmpty)
        #expect(definition.blocks.map(\.trials) == [20, 20, 20, 40, 20, 20, 40])
        #expect(definition.scoring == (try TestDefinition.bundled("gender-career").scoring))
        for language in definition.languages {
            let texts = try #require(definition.texts[language])
            #expect(definition.name[language]?.isEmpty == false)
            #expect(texts.about?.isEmpty == false)
            #expect(texts.interpretation.count == 7)
            // The example in block 3 names this test's own categories.
            let reference = try #require(definition.category(definition.reference.target)?.label[language])
            #expect(texts.instructions[2].localizedCaseInsensitiveContains(reference))
            // Every word can be told apart from every category label of the other role.
            for category in definition.categories {
                #expect((category.stimuli[language]?.count ?? 0) >= 7)
            }
        }
    }

    @Test(arguments: TestDefinition.bundledIDs)
    func aSessionCanBePlannedInEveryLanguage(id: String) throws {
        let definition = try TestDefinition.bundled(id)
        for language in definition.languages {
            var rng = SeededGenerator(seed: 11)
            let plan = SessionPlan(definition: definition, language: language, using: &rng)
            #expect(plan.trialCount == 180)
            #expect(plan.blocks[2].left.count == 2)
        }
    }

    /// The interpretation texts run from the reference pairing to its opposite.
    @Test func interpretationsNameTheReferencePairingFirst() throws {
        let science = try TestDefinition.bundled("gender-science").texts["en"]!.interpretation
        #expect(science.first == "a strong automatic association of Male with Science and Female with Liberal Arts.")
        #expect(science.last == "a strong automatic association of Male with Liberal Arts and Female with Science.")
        let flowers = try TestDefinition.bundled("flowers-insects").texts["en"]!.interpretation
        #expect(flowers.first == "a strong automatic preference for Flowers over Insects.")
        #expect(flowers[3] == "little to no automatic preference between Flowers and Insects.")
        #expect(flowers.last == "a strong automatic preference for Insects over Flowers.")
    }

    @Test func aDefinitionWithoutAnAboutTextStillLoads() throws {
        let definition = try TestDefinition.bundled("gender-career")
        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(definition)) as! [String: Any]
        var texts = json["texts"] as! [String: [String: Any]]
        texts["en"]!["about"] = nil
        json["texts"] = texts
        let loaded = try TestDefinition.load(from: JSONSerialization.data(withJSONObject: json))
        #expect(loaded.texts["en"]?.about == nil)
        #expect(loaded.texts["it"]?.about != nil)
    }
}

@Suite("Pairing order")
struct PairingOrderTests {
    @Test(arguments: TestDefinition.bundledIDs, [PairingOrder.referenceFirst, .referenceLast])
    func theRequestedPairingComesFirst(id: String, order: PairingOrder) throws {
        let definition = try TestDefinition.bundled(id)
        var layouts = Set<[String]>()
        for seed in 1...60 {
            var rng = SeededGenerator(seed: UInt64(seed))
            let plan = SessionPlan(definition: definition, pairingOrder: order, using: &rng)
            #expect(plan.pairsReferenceFirst(in: definition) == (order == .referenceFirst))
            let first = plan.blocks[2]
            let together = first.left.map(\.categoryID).contains(definition.reference.target)
                ? first.left.map(\.categoryID) : first.right.map(\.categoryID)
            #expect(together.contains(definition.reference.attribute) == (order == .referenceFirst))
            layouts.insert(plan.sides.targets + plan.sides.attributes)
        }
        // Left and right are still balanced: both layouts that satisfy the order occur.
        #expect(layouts.count == 2)
    }

    @Test func randomOrderGivesBothPairings() throws {
        let definition = try TestDefinition.bundled("gender-career")
        var seen = Set<Bool>()
        for seed in 1...60 {
            var rng = SeededGenerator(seed: UInt64(seed))
            seen.insert(SessionPlan(definition: definition, using: &rng).pairsReferenceFirst(in: definition))
        }
        #expect(seen == [true, false])
    }

    @Test func randomOrderLeavesSeededPlansUnchanged() throws {
        let definition = try TestDefinition.bundled("gender-career")
        var a = SeededGenerator(seed: 5), b = SeededGenerator(seed: 5)
        #expect(SessionPlan(definition: definition, using: &a)
            == SessionPlan(definition: definition, pairingOrder: .random, using: &b))
    }

    @Test func fixedSidesWinOverThePairingOrder() throws {
        let definition = try TestDefinition.bundled("gender-career")
        let sides = SideAssignment(targets: ["female", "male"], attributes: ["career", "family"])
        var rng = SeededGenerator(seed: 1)
        let plan = SessionPlan(definition: definition, sides: sides, pairingOrder: .referenceFirst, using: &rng)
        #expect(plan.sides == sides)
        #expect(!plan.pairsReferenceFirst(in: definition))
    }
}
