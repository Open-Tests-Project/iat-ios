//
//  TestRunner.swift
//  iat
//
//  Runs one session of a test on screen: shows the stimuli, takes the
//  responses and tells IATCore's Session when each happened.
//
//  Timing, on one clock (CACurrentMediaTime, in seconds):
//  - onset: the targetTimestamp of the first display frame after the stimulus
//    is set, that is when that frame reaches the screen (resolution: one frame).
//    During a block a display link keeps the screen at its highest refresh
//    rate (120 Hz on ProMotion iPhones, with CADisableMinimumFrameDurationOnPhone
//    in Info.plist; otherwise iOS caps display links there at 60 Hz);
//  - response: the UITouch timestamp at touch-down on a response button, or,
//    in a session answered with a keyboard, the UIPress timestamp at key-down.
//  See ResearchEnvironment.swift, which records the same in exported sessions.
//

import Foundation
import IATCore
import Observation
import QuartzCore
import UIKit

@MainActor
@Observable
final class TestRunner {
    private(set) var session: Session
    /// The current trial's stimulus is on screen.
    private(set) var isStimulusVisible = false
    /// The last response was on the wrong side: show the red X.
    private(set) var showsError = false
    let participant: String
    /// What this session is answered with; answers from anything else are ignored.
    let input: SessionRecord.ResponseInput
    let startedAt: Date
    private(set) var finishedAt: Date?
    /// The size of the app's window and the text size setting when the session started.
    @ObservationIgnored let windowSize: CGSize?
    @ObservationIgnored let textScale: Double
    /// The pictures of the test, decoded before the first block.
    @ObservationIgnored let pictures: [String: UIImage]
    /// The side of the square a picture is shown in, in points.
    @ObservationIgnored let pictureSide: CGFloat

    @ObservationIgnored private let interTrialInterval: Duration
    @ObservationIgnored private let frameClock = FrameClock()
    @ObservationIgnored private var pendingStimulus: Task<Void, Never>?

    init(definition: TestDefinition, language: String, pairingOrder: PairingOrder,
         participant: String, input: SessionRecord.ResponseInput = .touch, now: Date = Date()) {
        // `byParticipant` takes the order from the code, as it will be saved.
        let plan = SessionPlan(definition: definition, language: language, pairingOrder: pairingOrder,
                               participant: participant)
        self.session = Session(definition: definition, plan: plan)
        self.participant = participant
        self.input = input
        self.startedAt = now
        self.windowSize = SessionRecord.Environment.currentWindowSize
        self.textScale = SessionRecord.Environment.currentTextScale
        self.interTrialInterval = .milliseconds(definition.interTrialIntervalMs)
        let traits = UITraitCollection.current
        // Larger on iPad, as the words are.
        pictureSide = PictureDecoder.side * (traits.horizontalSizeClass == .regular ? Design.size(.tabletScale) : 1.0)
        pictures = PictureDecoder.images(of: definition, side: pictureSide, displayScale: max(traits.displayScale, 1))
    }

    /// What VoiceOver says for a stimulus: the word, or what the picture shows.
    func spokenText(for stimulus: String) -> String {
        session.definition.spokenText(for: stimulus, language: session.plan.language)
    }

    var texts: TestDefinition.Texts { session.definition.texts[session.plan.language]! }

    /// The block on screen, with its index in the plan.
    var block: (index: Int, block: SessionPlan.Block)? {
        switch session.phase {
        case let .instructions(index), let .trial(index, _): (index, session.plan.blocks[index])
        case .finished: nil
        }
    }

    var isShowingInstructions: Bool {
        if case .instructions = session.phase { true } else { false }
    }

    /// Leaves the instructions; the first stimulus follows after the inter-trial interval.
    func startBlock() {
        guard isShowingInstructions else { return }
        session.startBlock()
        frameClock.start()
        scheduleStimulus()
    }

    /// A response button was touched down, or a response key pressed, at
    /// `time` (seconds, CACurrentMediaTime clock).
    func respond(_ side: Side, at time: TimeInterval, from source: SessionRecord.ResponseInput = .touch) {
        guard source == input, isStimulusVisible else { return }
        switch session.respond(side, at: time) {
        case .incorrect:
            showsError = true
        case .correct:
            isStimulusVisible = false
            showsError = false
            switch session.phase {
            case .trial: scheduleStimulus()
            case .instructions: frameClock.stop()
            case .finished:
                frameClock.stop()
                finishedAt = Date()
            }
        case .ignored:
            break // the stimulus has not reached the screen yet
        }
    }

    /// Stops the timers, when the test is closed before the end.
    func stop() {
        pendingStimulus?.cancel()
        pendingStimulus = nil
        frameClock.stop()
    }

    /// A display link keeps the screen at its highest refresh rate (during a block).
    var keepsFullFrameRate: Bool { frameClock.isRunning }

    /// The score, once the session is finished.
    func score() -> DScore.Result? {
        guard session.isFinished else { return nil }
        return try? session.score()
    }

    private func scheduleStimulus() {
        pendingStimulus?.cancel()
        pendingStimulus = Task { [weak self, interTrialInterval] in
            try? await Task.sleep(for: interTrialInterval)
            guard !Task.isCancelled else { return }
            self?.showStimulus()
        }
    }

    private func showStimulus() {
        guard case .trial = session.phase, !isStimulusVisible else { return }
        isStimulusVisible = true
        showsError = false
        frameClock.start() // already running during a block; this is a safeguard
        frameClock.atNextFrame { [weak self] onset in
            self?.session.stimulusShown(at: onset)
        }
    }
}

/// A display link that runs at the screen's highest refresh rate while a block
/// is on screen, so that the screen does not slow down between stimuli, and
/// reports when the next frame reaches the screen.
@MainActor
private final class FrameClock: NSObject {
    private var link: CADisplayLink?
    private var handler: ((CFTimeInterval) -> Void)?

    var isRunning: Bool { link != nil }

    func start() {
        guard link == nil else { return }
        let link = CADisplayLink(target: self, selector: #selector(frame(_:)))
        let fastest = Float(UIScreen.main.maximumFramesPerSecond)
        link.preferredFrameRateRange = CAFrameRateRange(minimum: fastest, maximum: fastest, preferred: fastest)
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    func stop() {
        link?.invalidate()
        link = nil
        handler = nil
    }

    /// Calls `handler` with the targetTimestamp of the next frame: the frame
    /// that shows what the app changed in this turn of the run loop.
    func atNextFrame(_ handler: @escaping (CFTimeInterval) -> Void) {
        self.handler = handler
    }

    @objc private func frame(_ link: CADisplayLink) {
        guard let handler else { return }
        self.handler = nil
        handler(link.targetTimestamp)
    }
}
