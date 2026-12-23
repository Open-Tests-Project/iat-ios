//
//  KeyCatcher.swift
//  iat
//

import GameController
import SwiftUI
import UIKit

/// Takes the keys of a hardware keyboard while a session answered with one
/// is on screen, and reports each of `keys` with the time it went down.
///
/// A key is known by its place on the keyboard (its HID usage), not by the
/// letter the chosen layout gives it: E and I are the same two keys whatever
/// language the keyboard is set to. A key held down is reported once.
struct KeyCatcher: UIViewRepresentable {
    var keys: Set<UIKeyboardHIDUsage>
    var onKey: (UIKeyboardHIDUsage, TimeInterval) -> Void

    func makeUIView(context: Context) -> KeyView { KeyView() }

    func updateUIView(_ view: KeyView, context: Context) {
        view.keys = keys
        view.onKey = onKey
        // Something else may have taken the keys since (a dialog, for example).
        view.takeKeys()
    }
}

final class KeyView: UIView {
    var keys: Set<UIKeyboardHIDUsage> = []
    var onKey: ((UIKeyboardHIDUsage, TimeInterval) -> Void)?

    override var canBecomeFirstResponder: Bool { true }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        takeKeys()
    }

    func takeKeys() {
        guard window != nil, !isFirstResponder else { return }
        becomeFirstResponder()
    }

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        var others: Set<UIPress> = []
        for press in presses {
            if let code = press.key?.keyCode, keys.contains(code) {
                // The same time base as a touch and as the display link.
                onKey?(code, press.timestamp)
            } else {
                others.insert(press)
            }
        }
        if !others.isEmpty { super.pressesBegan(others, with: event) }
    }
}

/// Whether a hardware keyboard is connected to the device.
enum HardwareKeyboard {
    @MainActor
    static var isConnected: Bool {
        UITestSupport.pretendsAKeyboardIsConnected || GCKeyboard.coalesced != nil
    }
}
