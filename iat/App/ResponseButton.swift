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

    func makeUIView(context: Context) -> UIButton {
        var configuration = UIButton.Configuration.gray()
        configuration.cornerStyle = .large
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
            var attributes = attributes
            attributes.font = UIFont.preferredFont(forTextStyle: .title2).bold
            return attributes
        }
        let button = UIButton(configuration: configuration)
        button.isExclusiveTouch = true
        button.addTarget(context.coordinator, action: #selector(Coordinator.touchDown(_:event:)), for: .touchDown)
        return button
    }

    func updateUIView(_ button: UIButton, context: Context) {
        context.coordinator.action = action
        button.configuration?.title = title
        button.accessibilityIdentifier = identifier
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

private extension UIFont {
    var bold: UIFont {
        fontDescriptor.withSymbolicTraits(.traitBold).map { UIFont(descriptor: $0, size: 0) } ?? self
    }
}
