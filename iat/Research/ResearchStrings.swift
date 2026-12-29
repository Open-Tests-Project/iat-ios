//
//  ResearchStrings.swift
//  iat
//
//  What the research-mode screens put together from the app's texts.
//

import Foundation
import IATCore

extension AppStrings {
    /// The label of a pairing order for a test, for example "Male + Career first".
    func label(for order: PairingOrder, in definition: TestDefinition, language: String) -> String {
        guard order != .random else { return random }
        guard order != .byParticipant else { return pairingByParticipant }
        let reference = definition.reference
        let attribute = order == .referenceFirst
            ? reference.attribute
            : definition.attributes.first { $0.id != reference.attribute }?.id ?? reference.attribute
        func label(_ id: String) -> String { definition.category(id)?.label[language] ?? id }
        return AppStrings.fill(pairingFirst, ["pairing": "\(label(reference.target)) + \(label(attribute))"])
    }
}

extension SessionRecord {
    /// The D-score with three decimals and a dot, as the result screen shows it.
    var formattedScore: String? {
        guard let d = score?.d else { return nil }
        return Self.formatted(d, decimals: 3)
    }

    /// A number with a dot, whatever the device's region, as in the exported files.
    static func formatted(_ value: Double, decimals: Int) -> String {
        String(format: "%.\(decimals)f", locale: Locale(identifier: "en_US_POSIX"), value)
    }
}
