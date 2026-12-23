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
                    Text(test.displayName(in: model.language)).tag(test.id)
                }
            }
        } label: {
            Label {
                Text(strings.chooseTest).foregroundStyle(.primary)
            } icon: {
                Image(systemName: "chevron.up.chevron.down").foregroundStyle(Color.accentColor)
            }
            .font(.body.weight(.medium))
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .tint(.primary) // a menu draws its label in the tint colour
        .accessibilityIdentifier("testPicker")
    }
}

/// Tells whoever holds the device that sessions are being saved, with which
/// time point when the researcher set one, and when the keyboard answers.
struct ResearchBadge: View {
    @Environment(AppModel.self) private var model
    @Environment(ResearchModel.self) private var research

    var body: some View {
        let strings = ResearchStrings.for(model.language)
        VStack(alignment: .leading, spacing: 6) {
            Label(strings.researchMode, systemImage: "tray.and.arrow.down")
                .font(.footnote.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(.tint.opacity(0.15), in: Capsule())
                .foregroundStyle(.tint)
                .accessibilityIdentifier("researchBadge")
            if let timePoint = research.currentTimePoint {
                Text("\(strings.timePoint): \(timePoint)")
                    .font(.footnote)
                    .foregroundStyle(.readableSecondary)
                    .accessibilityIdentifier("timePointNote")
            }
            if research.responseInput == .keyboard {
                Text(strings.answersNote)
                    .font(.footnote)
                    .foregroundStyle(.readableSecondary)
                    .accessibilityIdentifier("answersNote")
            }
        }
    }
}
