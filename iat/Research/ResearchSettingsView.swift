//
//  ResearchSettingsView.swift
//  iat
//
//  The researcher's screen: which test to give, research mode and its
//  options, and the way to the saved sessions.
//

import IATCore
import SwiftUI

struct ResearchSettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(ResearchModel.self) private var research
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var model = model
        @Bindable var research = research
        let strings = ResearchStrings.for(model.language)

        NavigationStack {
            Form {
                Section(strings.test) {
                    Picker(strings.chooseTest, selection: $model.selectedTestID) {
                        ForEach(model.tests, id: \.id) { test in
                            Text(test.name[model.language] ?? test.id).tag(test.id)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                    .accessibilityIdentifier("settingsTestPicker")
                }

                Section {
                    Toggle(strings.researchMode, isOn: $research.isEnabled)
                        .accessibilityIdentifier("researchModeToggle")
                } footer: {
                    Text(strings.researchModeFooter)
                }

                if research.isEnabled {
                    Section {
                        Toggle(strings.showScore, isOn: $research.showsScoreToParticipant)
                            .accessibilityIdentifier("showScoreToggle")
                    } footer: {
                        Text(strings.showScoreFooter)
                    }

                    Section {
                        Picker(strings.firstPairing, selection: $research.chosenPairingOrder) {
                            ForEach(PairingOrder.allCases, id: \.self) { order in
                                Text(strings.label(for: order, in: model.definition, language: model.language))
                                    .tag(order)
                            }
                        }
                        .accessibilityIdentifier("pairingOrderPicker")
                    } footer: {
                        Text(strings.firstPairingFooter)
                    }
                }

                // Sessions stay reachable after research mode is switched off,
                // so that saved data can always be exported or deleted.
                if research.isEnabled || !research.sessions.isEmpty {
                    Section {
                        NavigationLink {
                            SavedSessionsView()
                        } label: {
                            LabeledContent(strings.savedSessions, value: "\(research.sessions.count)")
                        }
                        .accessibilityIdentifier("savedSessionsLink")
                    }
                }
            }
            .navigationTitle(strings.settings)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(strings.done) { dismiss() }
                        .accessibilityIdentifier("settingsDone")
                }
            }
        }
    }
}
