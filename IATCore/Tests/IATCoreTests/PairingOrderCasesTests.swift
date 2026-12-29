import Foundation
import Testing
@testable import IATCore

// The pairing order `byParticipant`: which pairing a session shows first,
// worked out from the participant code. The shared cases
// (`iat/cases/pairing-order-cases.json` in the shared repository) hold every
// app to one rule, so that a participant has the same order on any device.

private struct PairingCases: Decodable {
    struct Case: Decodable {
        var name: String
        var participant: String
        /// Nil when the order is drawn.
        var referencePairingFirst: Bool?
    }
    var format: String
    var formatVersion: Int
    var cases: [Case]
}

private func sharedCases() throws -> [PairingCases.Case] {
    let url = try #require(Bundle.module.url(forResource: "pairing-order-cases", withExtension: "json"))
    let file = try JSONDecoder().decode(PairingCases.self, from: Data(contentsOf: url))
    #expect(file.format == "open-tests/iat-pairing-order-cases" && file.formatVersion == 1)
    return file.cases
}

private func singleTarget() throws -> TestDefinition {
    let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
    return try TestImport.read(Data(contentsOf: root.appending(path: "examples/coffee-single-target.json"))).definition
}

private func plan(_ definition: TestDefinition, seed: UInt64, order: PairingOrder, participant: String) -> SessionPlan {
    var rng = SeededGenerator(seed: seed)
    return SessionPlan(definition: definition, pairingOrder: order, participant: participant, using: &rng)
}

@Suite("Pairing order from the participant code")
struct PairingOrderCasesTests {
    @Test func everySharedCodeHasTheOrderItsCaseSays() throws {
        let cases = try sharedCases()
        #expect(cases.count == 27)
        #expect(Set(cases.map(\.name)).count == cases.count, "two cases have the same name")
        for item in cases {
            #expect(PairingOrder.referenceFirst(forParticipant: item.participant) == item.referencePairingFirst,
                    "\(item.name)")
        }
        // The cases hold all three answers.
        #expect(Set(cases.map(\.referencePairingFirst)) == [true, false, nil])
    }

    @Test func codesNumberedOneAfterTheOtherTakeTurns() {
        let orders = (1...40).map { PairingOrder.referenceFirst(forParticipant: String(format: "P%02d", $0)) }
        #expect(orders == (1...40).map { $0 % 2 == 1 })
    }

    @Test func onlyByParticipantLooksAtTheCode() {
        for order in [PairingOrder.random, .referenceFirst, .referenceLast] {
            #expect(order.resolved(forParticipant: "P01") == order && order.resolved(forParticipant: "") == order)
        }
        #expect(PairingOrder.byParticipant.resolved(forParticipant: "P01") == .referenceFirst)
        #expect(PairingOrder.byParticipant.resolved(forParticipant: "P02") == .referenceLast)
        #expect(PairingOrder.byParticipant.resolved(forParticipant: "  ") == .random)
    }

    /// One code of each kind: a digit at the end, odd and even, and two that the hash decides.
    @Test(arguments: [("P01", true), ("P02", false), ("anna", false), ("bruno", true)])
    func aSessionHasTheOrderOfItsParticipant(code: String, first: Bool) throws {
        #expect(PairingOrder.referenceFirst(forParticipant: code) == first)
        // A test that draws both sides, and one that draws only which target is where.
        let drawsSides = try TestDefinition.bundled("gender-career")
        let drawsTargets = try singleTarget()
        #expect(drawsSides.counterbalancing == .randomSides && drawsTargets.counterbalancing == .randomPairingOrder)
        for definition in [drawsSides, drawsTargets] {
            for seed in 1...40 {
                let planned = plan(definition, seed: UInt64(seed), order: .byParticipant, participant: code)
                #expect(planned.pairsReferenceFirst(in: definition) == first, "\(definition.id), seed \(seed)")
                #expect(SessionPlan.pairsReferenceFirst(definition: definition, sides: planned.sides) == first)
            }
        }
        // What stays to chance still varies: the same participant is not always given the same sides.
        let sides = Set((1...40).map { plan(drawsSides, seed: UInt64($0), order: .byParticipant, participant: code).sides.targets })
        #expect(sides.count == 2)
    }

    @Test func withoutACodeTheOrderIsDrawn() throws {
        let definition = try TestDefinition.bundled("gender-career")
        for code in ["", "   "] {
            let orders = Set((1...60).map {
                plan(definition, seed: UInt64($0), order: .byParticipant, participant: code).pairsReferenceFirst(in: definition)
            })
            #expect(orders == [true, false])
        }
        // And it is the order `random` draws from the same seed.
        for seed in 1...20 {
            #expect(plan(definition, seed: UInt64(seed), order: .byParticipant, participant: "")
                    == plan(definition, seed: UInt64(seed), order: .random, participant: ""))
        }
    }

    @Test func aStudyFileMayAskForIt() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        var study = try #require(JSONSerialization.jsonObject(
            with: Data(contentsOf: root.appending(path: "examples/coffee-tea-study.json"))) as? [String: Any])
        study["pairingOrder"] = "byParticipant"
        let read = try TestImport.read(JSONSerialization.data(withJSONObject: study))
        #expect(read.study?.pairingOrder == .byParticipant)
    }
}
