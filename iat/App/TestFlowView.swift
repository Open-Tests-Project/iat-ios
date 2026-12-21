//
//  TestFlowView.swift
//  iat
//
//  The test from the first instructions to the result: instructions before
//  each block, the trials, then the result.
//

import IATCore
import SwiftUI

struct TestFlowView: View {
    @Environment(AppModel.self) private var model
    @Environment(ResearchModel.self) private var research
    @State private var runner: TestRunner
    @State private var confirmsStop = false
    private let onClose: () -> Void

    init(definition: TestDefinition, language: String, pairingOrder: PairingOrder,
         participant: String, onClose: @escaping () -> Void) {
        _runner = State(initialValue: TestRunner(
            definition: definition, language: language,
            pairingOrder: pairingOrder, participant: participant))
        self.onClose = onClose
    }

    var body: some View {
        Group {
            if runner.session.isFinished {
                NavigationStack {
                    ResultView(runner: runner, showsScore: research.showsScore, onDone: onClose)
                }
            } else if let (index, block) = runner.block {
                VStack(spacing: 0) {
                    BlockHeader(number: index + 1, of: runner.session.plan.blocks.count,
                                block: block, or: runner.texts.or)
                    if runner.isShowingInstructions {
                        InstructionsView(text: block.instructions,
                                         continueTitle: runner.texts.continue,
                                         onContinue: runner.startBlock,
                                         onStop: { confirmsStop = true },
                                         stopTitle: model.strings.stopTest)
                    } else {
                        TrialView(runner: runner, block: block)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .frame(maxWidth: 900)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(uiColor: .systemBackground))
        .statusBarHidden(!runner.session.isFinished)
        .confirmationDialog(model.strings.stopTestQuestion, isPresented: $confirmsStop, titleVisibility: .visible) {
            Button(model.strings.stopTest, role: .destructive) {
                runner.stop()
                onClose()
            }
            .accessibilityIdentifier("confirmStopTest")
        }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            runner.stop()
        }
        .onChange(of: runner.finishedAt) { _, finishedAt in
            guard let finishedAt else { return }
            // Kept only in research mode; does nothing otherwise.
            research.save(runner.session, participant: runner.participant,
                          startedAt: runner.startedAt, finishedAt: finishedAt)
        }
    }
}

/// Block progress and the category labels of each side.
private struct BlockHeader: View {
    let number: Int
    let of: Int
    let block: SessionPlan.Block
    let or: String

    var body: some View {
        VStack(spacing: 4) {
            Text("\(number)/\(of)")
                .font(.footnote.monospacedDigit())
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("blockProgress")
            HStack(alignment: .top) {
                LabelColumn(labels: block.left, or: or, alignment: .leading)
                Spacer(minLength: 16)
                LabelColumn(labels: block.right, or: or, alignment: .trailing)
            }
        }
    }
}

private struct LabelColumn: View {
    let labels: [SessionPlan.Label]
    let or: String
    let alignment: HorizontalAlignment

    var body: some View {
        VStack(alignment: alignment, spacing: 2) {
            ForEach(Array(labels.enumerated()), id: \.offset) { index, label in
                if index > 0 {
                    Text(or).font(.title3).foregroundStyle(.secondary)
                }
                Text(label.text)
                    .font(.title.weight(.medium))
                    .foregroundStyle(TestColors.color(for: label.role, combined: labels.count > 1))
            }
        }
        .multilineTextAlignment(alignment == .leading ? .leading : .trailing)
        .accessibilityElement(children: .combine)
    }
}

enum TestColors {
    /// In blocks that combine a target and an attribute on each side, attribute
    /// labels and words are green, as the instructions say.
    static func color(for role: TestDefinition.Category.Role, combined: Bool) -> Color {
        combined && role == .attribute ? attribute : .primary
    }

    static let attribute = Color(red: 0.0, green: 0.6, blue: 0.2)
}

private struct InstructionsView: View {
    let text: String
    let continueTitle: String
    let onContinue: () -> Void
    let onStop: () -> Void
    let stopTitle: String

    var body: some View {
        VStack(spacing: 16) {
            ScrollView {
                Text(text)
                    .font(.body)
                    .frame(maxWidth: 640, alignment: .leading)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 16)
            }
            .accessibilityIdentifier("instructions")
            Button(action: onContinue) {
                Text(continueTitle)
                    .font(.title3.weight(.semibold))
                    .frame(maxWidth: 420)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .accessibilityIdentifier("continueButton")
            Button(stopTitle, role: .destructive, action: onStop)
                .font(.footnote)
                .accessibilityIdentifier("stopTest")
        }
    }
}

private struct TrialView: View {
    let runner: TestRunner
    let block: SessionPlan.Block

    var body: some View {
        let trial = runner.session.currentTrial
        VStack(spacing: 0) {
            Spacer()
            ZStack {
                if runner.isStimulusVisible, let trial {
                    Text(trial.stimulus)
                        .font(.system(size: 44, weight: .medium))
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                        .foregroundStyle(TestColors.color(for: trial.role, combined: block.left.count > 1))
                        .accessibilityIdentifier("stimulus")
                }
            }
            .frame(height: 80)
            ZStack {
                if runner.showsError {
                    Image(systemName: "xmark")
                        .font(.system(size: 64, weight: .bold))
                        .foregroundStyle(.red)
                        .accessibilityLabel("X")
                        .accessibilityIdentifier("errorX")
                }
            }
            .frame(height: 90)
            Spacer()
            HStack(spacing: 16) {
                ResponseButton(title: runner.texts.left, identifier: "leftButton") { time in
                    runner.respond(.left, at: time)
                }
                ResponseButton(title: runner.texts.right, identifier: "rightButton") { time in
                    runner.respond(.right, at: time)
                }
            }
            .frame(height: 110)
        }
    }
}
