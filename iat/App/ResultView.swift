//
//  ResultView.swift
//  iat
//

import IATCore
import SwiftUI

/// The end of the test: the D-score and what it suggests, or, when research
/// mode hides the score, a thank-you for the participant.
struct ResultView: View {
    @Environment(AppModel.self) private var model
    let runner: TestRunner
    let showsScore: Bool
    let onDone: () -> Void
    @ScaledMetric(relativeTo: .largeTitle) private var scoreSize = 48

    var body: some View {
        let texts = runner.texts
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if showsScore {
                    score(texts: texts)
                } else {
                    let strings = ResearchStrings.for(runner.session.plan.language)
                    Text(strings.thankYou)
                        .font(.largeTitle.bold())
                    Text(strings.handBack)
                        .font(.title3)
                }
            }
            .frame(maxWidth: 640, alignment: .leading)
            .frame(maxWidth: .infinity)
            .padding(24)
        }
        .accessibilityIdentifier("resultPage")
        .navigationTitle(texts.title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(action: onDone) {
                    Label(model.strings.done, systemImage: "checkmark")
                }
                // The system fills this button with the tint and draws the
                // tick in white, whatever the label asks for.
                .tint(Color(uiColor: Design.accentUnderWhite))
                .accessibilityIdentifier("doneButton")
            }
        }
    }

    @ViewBuilder
    private func score(texts: TestDefinition.Texts) -> some View {
        let name = runner.participant.trimmingCharacters(in: .whitespacesAndNewlines)
        VStack(alignment: .leading, spacing: 4) {
            Text(texts.participantName)
                .foregroundStyle(.readableSecondary)
            Text(name.isEmpty ? texts.unknownParticipant : name)
                .font(.title2.bold())
        }

        let strings = AppStrings.for(runner.session.plan.language)
        let result = runner.score()
        if let result, result.isValid, let d = result.d {
            let score = String(format: "%.3f", d)
            let scale = ScoreScale(d: d, definition: runner.session.definition,
                                   language: runner.session.plan.language)
            VStack(alignment: .leading, spacing: 4) {
                Text(texts.yourScore)
                    .foregroundStyle(.readableSecondary)
                Text(score)
                    .font(.system(size: scoreSize, weight: .bold).monospacedDigit())
                    .accessibilityIdentifier("dScore")
            }
            ScoreScaleView(scale: scale, accessibilityText: AppStrings.fill(strings.scaleDescription, [
                "score": score, "from": scale.negativeEnd, "to": scale.positiveEnd]))
            if let interpretation = runner.session.interpretation(for: result) {
                Text(interpretation)
                    .font(.title3)
            }
            Text(strings.caveat)
                .font(.callout)
                .foregroundStyle(.readableSecondary)
                .accessibilityIdentifier("caveat")
        } else {
            Text(texts.notValid)
                .font(.title3)
            if let result {
                Text(AppStrings.fill(strings.fastResponses, [
                    "fast": "\(result.fastCount)", "total": "\(result.trialCount)",
                    "limit": "\(Int(runner.session.definition.scoring.fastBelowMs))"]))
                    .foregroundStyle(.readableSecondary)
                    .accessibilityIdentifier("fastResponses")
            }
        }

        if !texts.moreInfo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            Text(markdown: Self.markdown(fromDefinitionText: texts.moreInfo))
                .foregroundStyle(.readableSecondary)
        }
    }

    /// The definitions' texts may contain `<br>` and bare URLs: make them
    /// Markdown line breaks and links.
    nonisolated static func markdown(fromDefinitionText text: String) -> String {
        let lines = text.replacingOccurrences(of: "<br>", with: "\n")
        return lines.replacing(/https?:\/\/[^\s<]+/) { match in
            let url = String(match.output)
            return "[\(url)](\(url))"
        }
    }
}
