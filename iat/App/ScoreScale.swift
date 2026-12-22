//
//  ScoreScale.swift
//  iat
//
//  The D-score on a scale from -1 to +1, with the bands of the definition's
//  thresholds and the pairing each end stands for.
//

import IATCore
import SwiftUI

struct ScoreScale: Equatable {
    /// The part of the D range the scale shows; scores beyond it sit at the end.
    static let limit = 1.0

    let d: Double
    let thresholds: [Double]
    /// The pairing a negative score points to, such as "Female + Career".
    let negativeEnd: String
    /// The pairing a positive score points to, such as "Male + Career".
    let positiveEnd: String

    init(d: Double, definition: TestDefinition, language: String) {
        self.d = d
        self.thresholds = definition.scoring.thresholds.sorted()
        let reference = definition.reference
        func label(_ id: String?) -> String {
            guard let id, let category = definition.category(id) else { return "" }
            return category.label[language] ?? category.label[definition.defaultLanguage] ?? id
        }
        positiveEnd = "\(label(reference.target)) + \(label(reference.attribute))"
        if let otherTarget = definition.targets.first(where: { $0.id != reference.target }) {
            negativeEnd = "\(label(otherTarget.id)) + \(label(reference.attribute))"
        } else {
            // A single target: the other end is the target with the other attribute.
            let otherAttribute = definition.attributes.first { $0.id != reference.attribute }?.id
            negativeEnd = "\(label(reference.target)) + \(label(otherAttribute))"
        }
    }

    /// Where a score sits on the scale, from 0 (left end) to 1 (right end).
    static func position(of value: Double) -> Double {
        (min(max(value, -limit), limit) + limit) / (2 * limit)
    }

    var markerPosition: Double { Self.position(of: d) }

    /// The band borders as positions on the scale, left to right.
    var bandEdges: [Double] {
        (thresholds.reversed().map { -$0 } + thresholds).map(Self.position(of:))
    }
}

struct ScoreScaleView: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let scale: ScoreScale
    let accessibilityText: String

    var body: some View {
        VStack(spacing: 8) {
            GeometryReader { geometry in
                let width = geometry.size.width
                let edges = [0] + scale.bandEdges + [1]
                let bands = edges.count - 1
                let gap = 2.0
                ZStack {
                    // Bands: lightest in the middle, darker towards each end.
                    HStack(spacing: gap) {
                        ForEach(0..<bands, id: \.self) { index in
                            let distance = abs(Double(index) - Double(bands - 1) / 2)
                            Rectangle()
                                .fill(Color.accentColor.opacity(0.12 + 0.22 * distance))
                                .frame(width: max(0, (edges[index + 1] - edges[index]) * width - gap))
                        }
                    }
                    .frame(width: width, height: 14)
                    .clipShape(Capsule())
                    .position(x: width / 2, y: 13)
                    Rectangle()
                        .fill(Color.secondary)
                        .frame(width: 2, height: 24)
                        .position(x: width / 2, y: 13)
                    Circle()
                        .fill(Color.accentColor)
                        .overlay(Circle().stroke(Color(uiColor: .systemBackground), lineWidth: 3))
                        .frame(width: 26, height: 26)
                        .position(x: min(max(scale.markerPosition * width, 13), width - 13), y: 13)
                }
            }
            .frame(height: 26)
            // Side by side; one under the other at the largest text sizes.
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
                : AnyLayout(HStackLayout(alignment: .top, spacing: 40))
            layout {
                Text(scale.negativeEnd)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(scale.positiveEnd)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .overlay(alignment: .top) {
                if !typeSize.isAccessibilitySize {
                    Text("0").foregroundStyle(.readableSecondary)
                }
            }
            .font(.footnote)
            .foregroundStyle(.readableSecondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityIdentifier("scoreScale")
    }
}
