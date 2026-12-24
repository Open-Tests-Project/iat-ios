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
    @Environment(\.colorScheme) private var deviceScheme
    /// A run to look at a test, from the editor: the score is shown and nothing is saved.
    private let isTrialRun: Bool
    private let onClose: () -> Void

    init(definition: TestDefinition, language: String, pairingOrder: PairingOrder,
         participant: String, responseInput: SessionRecord.ResponseInput = .touch,
         isTrialRun: Bool = false, onClose: @escaping () -> Void) {
        self.isTrialRun = isTrialRun
        _runner = State(initialValue: TestRunner(
            definition: definition, language: language,
            pairingOrder: pairingOrder, participant: participant, input: responseInput))
        self.onClose = onClose
    }

    var body: some View {
        Group {
            if runner.session.isFinished {
                NavigationStack {
                    ResultView(runner: runner, showsScore: isTrialRun || research.showsScore, onDone: onClose)
                }
            } else if let (index, block) = runner.block {
                VStack(spacing: 0) {
                    BlockHeader(number: index + 1, of: runner.session.plan.blocks.count,
                                block: block, or: runner.texts.or)
                    if runner.isShowingInstructions {
                        InstructionsView(text: instructions(of: block),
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
                .background {
                    if runner.input == .keyboard {
                        KeyCatcher(keys: [.keyboardE, .keyboardI, .keyboardSpacebar], onKey: pressed)
                            .accessibilityHidden(true)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(uiColor: .systemBackground))
        // From the first instructions to the last trial the screen is light on
        // every device, whatever its setting, so that every participant sees the
        // same screen. The result follows the device again.
        .environment(\.colorScheme, runner.session.isFinished ? deviceScheme : .light)
        .statusBarHidden(!runner.session.isFinished)
        // During the trials the screen grows with the text size up to a point, so
        // that the labels, the word and the buttons always fit without scrolling.
        // Instructions and result scroll, so they follow any text size.
        .dynamicTypeSize(runner.block != nil && !runner.isShowingInstructions
                         ? DynamicTypeSize.xSmall ... .accessibility1
                         : DynamicTypeSize.xSmall ... .accessibility5)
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
            guard let finishedAt, !isTrialRun else { return }
            // Kept only in research mode; does nothing otherwise.
            research.save(runner.session, participant: runner.participant,
                          startedAt: runner.startedAt, finishedAt: finishedAt,
                          answeredWith: runner.input,
                          window: runner.windowSize, textScale: runner.textScale)
        }
    }

    /// In a session answered with the keyboard, the instructions of every block
    /// start by saying which keys stand for the buttons they speak of.
    private func instructions(of block: SessionPlan.Block) -> String {
        guard runner.input == .keyboard else { return block.instructions }
        return ResearchStrings.for(model.language).keyboardInstructions + "\n" + block.instructions
    }

    /// A key of the keyboard went down at `time`: E answers left and I right;
    /// the space bar leaves the instructions.
    private func pressed(_ key: UIKeyboardHIDUsage, at time: TimeInterval) {
        guard !confirmsStop else { return }
        switch key {
        case .keyboardE: runner.respond(.left, at: time, from: .keyboard)
        case .keyboardI: runner.respond(.right, at: time, from: .keyboard)
        case .keyboardSpacebar: runner.startBlock()
        default: break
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
                .foregroundStyle(.readableSecondary)
                .accessibilityIdentifier("blockProgress")
            HStack(alignment: .top) {
                LabelColumn(labels: block.left, or: or, combined: block.combinesRoles, alignment: .leading)
                Spacer(minLength: 16)
                LabelColumn(labels: block.right, or: or, combined: block.combinesRoles, alignment: .trailing)
            }
        }
    }
}

private struct LabelColumn: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    let labels: [SessionPlan.Label]
    let or: String
    /// Whether the block shows targets and attributes together.
    let combined: Bool
    let alignment: HorizontalAlignment

    var body: some View {
        VStack(alignment: alignment, spacing: 2) {
            ForEach(Array(labels.enumerated()), id: \.offset) { index, label in
                if index > 0 {
                    Text(or).font(sizeClass == .regular ? .title : .title3).foregroundStyle(.secondary)
                }
                Text(label.text)
                    .font((sizeClass == .regular ? Font.largeTitle : Font.title).weight(.medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                    .foregroundStyle(TestColors.color(for: label.role, combined: combined))
            }
        }
        .multilineTextAlignment(alignment == .leading ? .leading : .trailing)
        .accessibilityElement(children: .combine)
    }
}

/// In a session answered with the keyboard, the place of a response button:
/// the key to press and the side it stands for. It does not answer a touch.
private struct KeyHint: View {
    let key: String
    let title: String
    let identifier: String

    var body: some View {
        VStack(spacing: 6) {
            Text(key)
                .font(.title.weight(.semibold).monospaced())
                .frame(minWidth: 48, minHeight: 48)
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.primary.opacity(0.6), lineWidth: 1.5))
            Text(title)
                .font(.title3.weight(.medium))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color(uiColor: .separator), style: StrokeStyle(lineWidth: 1, dash: [6, 4])))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(identifier)
    }
}

enum TestColors {
    /// In blocks that combine a target and an attribute on each side, attribute
    /// labels and words are green, as the instructions say.
    static func color(for role: TestDefinition.Category.Role, combined: Bool) -> Color {
        combined && role == .attribute ? attribute : .primary
    }

    /// On white, the colour of the test screens, the contrast is 5.1 to 1. The
    /// lighter green is for the editor on a dark screen.
    static let attribute = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.35, green: 0.85, blue: 0.45, alpha: 1)
            : UIColor(red: 0.0, green: 0.5, blue: 0.18, alpha: 1)
    })
}

private struct InstructionsView: View {
    let text: String
    let continueTitle: String
    let onContinue: () -> Void
    let onStop: () -> Void
    let stopTitle: String

    private var paragraphs: [String] {
        text.components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    var body: some View {
        VStack(spacing: 16) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    // One text per paragraph: VoiceOver reads them one at a time.
                    ForEach(Array(paragraphs.enumerated()), id: \.offset) { _, paragraph in
                        Text(paragraph)
                            .font(.body)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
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
            Button(action: onStop) {
                Text(stopTitle)
                    .font(.callout)
                    .foregroundStyle(.readableSecondary)
                    .frame(minHeight: 44)
                    .padding(.horizontal, 12)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("stopTest")
        }
    }
}

private struct TrialView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.horizontalSizeClass) private var sizeClass
    let runner: TestRunner
    let block: SessionPlan.Block
    @ScaledMetric(relativeTo: .largeTitle) private var stimulusSize = 44
    @ScaledMetric(relativeTo: .largeTitle) private var errorSize = 64
    @ScaledMetric(relativeTo: .title2) private var buttonHeight = 110

    var body: some View {
        let trial = runner.session.currentTrial
        // Larger on iPad, so the word takes about as much of the screen as on iPhone.
        let scale = sizeClass == .regular ? 1.6 : 1.0
        let stimulusSize = stimulusSize * scale
        let errorSize = errorSize * scale
        VStack(spacing: 0) {
            Spacer()
            ZStack {
                if runner.isStimulusVisible, let trial, let picture = runner.pictures[trial.stimulus] {
                    // Whole, with its proportions, in a square of the same size for every picture.
                    Image(uiImage: picture)
                        .resizable()
                        .interpolation(.high)
                        .scaledToFit()
                        .background(.white)
                        .frame(maxWidth: runner.pictureSide, maxHeight: runner.pictureSide)
                        .accessibilityLabel(runner.spokenText(for: trial.stimulus))
                        .accessibilityIdentifier("stimulus")
                } else if runner.isStimulusVisible, let trial {
                    Text(trial.stimulus)
                        .font(.system(size: stimulusSize, weight: .medium))
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                        .foregroundStyle(TestColors.color(for: trial.role, combined: block.combinesRoles))
                        .accessibilityIdentifier("stimulus")
                }
            }
            // A test with pictures keeps their room for its words too, so that nothing moves.
            .frame(minHeight: stimulusSize * 1.8,
                   idealHeight: runner.pictures.isEmpty ? stimulusSize * 1.8 : runner.pictureSide,
                   maxHeight: runner.pictures.isEmpty ? stimulusSize * 1.8 : runner.pictureSide)
            ZStack {
                if runner.showsError {
                    Image(systemName: "xmark")
                        .font(.system(size: errorSize, weight: .bold))
                        .foregroundStyle(.red)
                        .accessibilityLabel(model.strings.wrongSide)
                        .accessibilityIdentifier("errorX")
                }
            }
            .frame(height: errorSize * 1.4)
            Spacer()
            HStack(spacing: 16) {
                if runner.input == .keyboard {
                    // The keys answer; these only say which key is which side.
                    KeyHint(key: "E", title: runner.texts.left, identifier: "leftKey")
                    KeyHint(key: "I", title: runner.texts.right, identifier: "rightKey")
                } else {
                    ResponseButton(title: runner.texts.left, identifier: "leftButton") { time in
                        runner.respond(.left, at: time)
                    }
                    ResponseButton(title: runner.texts.right, identifier: "rightButton") { time in
                        runner.respond(.right, at: time)
                    }
                }
            }
            .frame(height: min(buttonHeight, 200))
        }
        // VoiceOver says each word as it appears, and each mistake.
        .onChange(of: runner.isStimulusVisible) { _, visible in
            guard visible, UIAccessibility.isVoiceOverRunning, let stimulus = runner.session.currentTrial?.stimulus else { return }
            AccessibilityNotification.Announcement(runner.spokenText(for: stimulus)).post()
        }
        .onChange(of: runner.showsError) { _, error in
            guard error, UIAccessibility.isVoiceOverRunning else { return }
            AccessibilityNotification.Announcement(model.strings.wrongSide).post()
        }
    }
}
