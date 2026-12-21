//
//  LegacyTestFlow.swift
//  iat
//
//  The test screens of 1.x (storyboard and Objective-C), shown by the SwiftUI
//  app until step 2 of the rewrite replaces them with IATCore's Session.
//

import SwiftUI
import UIKit

struct LegacyTestFlow: UIViewControllerRepresentable {
    /// Called when the participant closes the results screen.
    var onFinish: () -> Void

    /// Draws the sides and stimuli of a new session and stores the participant
    /// name, as the 1.x start screen did.
    static func prepareSession(participantName: String) {
        XYZText().initTask()
        UserDefaults.standard.set(participantName, forKey: "partecipantName")
    }

    func makeUIViewController(context: Context) -> UINavigationController {
        let storyboardName = UIDevice.current.userInterfaceIdiom == .pad ? "Main_iPad" : "Main_iPhone"
        let storyboard = UIStoryboard(name: storyboardName, bundle: nil)
        let navigation = UINavigationController(
            rootViewController: storyboard.instantiateViewController(withIdentifier: "iat01Intro"))
        navigation.navigationBar.isHidden = true // the results screen shows it again
        navigation.delegate = context.coordinator
        return navigation
    }

    func updateUIViewController(_ navigation: UINavigationController, context: Context) {
        context.coordinator.onFinish = onFinish
    }

    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    @MainActor
    final class Coordinator: NSObject, UINavigationControllerDelegate {
        var onFinish: () -> Void

        init(onFinish: @escaping () -> Void) { self.onFinish = onFinish }

        func navigationController(_ navigationController: UINavigationController,
                                  willShow viewController: UIViewController, animated: Bool) {
            // 1.x ended on the results screen with no way back; add one.
            guard viewController is XYZExplanationWebView,
                  viewController.navigationItem.rightBarButtonItem == nil else { return }
            let done = UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak self] _ in
                self?.onFinish()
            })
            done.accessibilityIdentifier = "doneButton"
            viewController.navigationItem.rightBarButtonItem = done
        }
    }
}
