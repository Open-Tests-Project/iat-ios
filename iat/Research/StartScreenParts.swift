//
//  StartScreenParts.swift
//  iat
//
//  What research mode and the choice of tests add to the start screen.
//

import SwiftUI

/// A menu to choose which test to give.
struct TestPicker: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        let strings = ResearchStrings.for(model.language)
        Menu {
            Picker(strings.chooseTest, selection: $model.selectedTestID) {
                ForEach(model.tests, id: \.id) { test in
                    Text(test.name[model.language] ?? test.id).tag(test.id)
                }
            }
        } label: {
            Label(strings.chooseTest, systemImage: "chevron.up.chevron.down")
                .font(.subheadline.weight(.medium))
        }
        .accessibilityIdentifier("testPicker")
    }
}

/// Tells whoever holds the device that sessions are being saved.
struct ResearchBadge: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Label(ResearchStrings.for(model.language).researchMode, systemImage: "tray.and.arrow.down")
            .font(.footnote.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(.tint.opacity(0.15), in: Capsule())
            .foregroundStyle(.tint)
            .accessibilityIdentifier("researchBadge")
    }
}
