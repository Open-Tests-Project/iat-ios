//
//  ResponseButton.swift
//  iat
//

import SwiftUI
import UIKit

/// A response button that reports the moment the finger touches it, with the
/// touch's own timestamp. SwiftUI buttons act on touch-up and carry no time.
struct ResponseButton: UIViewRepresentable {
    var title: String
    var identifier: String
    var action: (TimeInterval) -> Void

    func makeUIView(context: Context) -> TimedButton {
        // The fill and the words are the trial screen's own, the same on
        // every device and every version of the system.
        var configuration = UIButton.Configuration.filled()
        configuration.baseBackgroundColor = Design.instrument(.answer)
        configuration.baseForegroundColor = Design.instrument(.onAnswer)
        configuration.cornerStyle = .large
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
            var attributes = attributes
            // Grows with the text size, but stays small enough for both buttons
            // to fit side by side with words like "sinistra".
            let base = UIFont.preferredFont(forTextStyle: .title2, compatibleWith: .init(preferredContentSizeCategory: .large)).bold
            attributes.font = UIFontMetrics(forTextStyle: .title2).scaledFont(for: base, maximumPointSize: Design.size(.answerLabelMax))
            return attributes
        }
        let button = TimedButton(configuration: configuration)
        button.isExclusiveTouch = true
        button.addTarget(context.coordinator, action: #selector(Coordinator.touchDown(_:event:)), for: .touchDown)
        // VoiceOver's double tap does not send touch-down: answer at activation time.
        button.onAccessibilityActivate = { [weak coordinator = context.coordinator] in
            coordinator?.action(CACurrentMediaTime())
        }
        return button
    }

    func updateUIView(_ button: TimedButton, context: Context) {
        context.coordinator.action = action
        button.configuration?.title = title
        button.accessibilityIdentifier = identifier
    }

    /// Takes the space SwiftUI offers instead of insisting on the title's width.
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: TimedButton, context: Context) -> CGSize? {
        let natural = uiView.intrinsicContentSize
        return CGSize(width: proposal.width ?? natural.width, height: proposal.height ?? natural.height)
    }

    func makeCoordinator() -> Coordinator { Coordinator(action: action) }

    @MainActor
    final class Coordinator: NSObject {
        var action: (TimeInterval) -> Void

        init(action: @escaping (TimeInterval) -> Void) { self.action = action }

        @objc func touchDown(_ sender: UIButton, event: UIEvent) {
            let touch = event.allTouches?.first { $0.view === sender } ?? event.allTouches?.first
            action(touch?.timestamp ?? CACurrentMediaTime())
        }
    }
}

/// A button that also answers VoiceOver's activation.
final class TimedButton: UIButton {
    var onAccessibilityActivate: (() -> Void)?

    override func accessibilityActivate() -> Bool {
        guard let onAccessibilityActivate else { return super.accessibilityActivate() }
        onAccessibilityActivate()
        return true
    }
}

private extension UIFont {
    var bold: UIFont {
        fontDescriptor.withSymbolicTraits(.traitBold).map { UIFont(descriptor: $0, size: 0) } ?? self
    }
}
