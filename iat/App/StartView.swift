//
//  StartView.swift
//  iat
//

import IATCore
import SwiftUI

/// The first screen: who is taking the test, and the way into it.
struct StartView: View {
    @Environment(AppModel.self) private var model
    @Environment(ResearchModel.self) private var research
    @State private var participantName = ""
    @State private var showsInfo = false
    @State private var showsSettings = false
    @State private var launch: TestLaunch?
    @FocusState private var nameFieldFocused: Bool

    var body: some View {
        let texts = model.texts
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(texts.testType)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .textCase(.uppercase)
                        Text(texts.title)
                            .font(.largeTitle.bold())
                            .accessibilityAddTraits(.isHeader)
                        if let about = texts.about {
                            Text(about)
                                .foregroundStyle(.secondary)
                        }
                        TestPicker()
                            .padding(.top, 6)
                        if research.isEnabled {
                            ResearchBadge()
                                .padding(.top, 6)
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text(texts.enterParticipantName)
                            .font(.headline)
                        TextField(texts.participantName.trimmingCharacters(in: CharacterSet(charactersIn: ": ")), text: $participantName)
                            .textFieldStyle(.roundedBorder)
                            .font(.title3)
                            .textContentType(.name)
                            .autocorrectionDisabled()
                            .submitLabel(.done)
                            .focused($nameFieldFocused)
                            .onSubmit { nameFieldFocused = false }
                            .accessibilityLabel(texts.enterParticipantName)
                            .accessibilityIdentifier("participantName")
                    }
                }
                .frame(maxWidth: 600, alignment: .leading)
                .frame(maxWidth: .infinity)
                .padding(24)
            }
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom) {
                Button(action: start) {
                    Text(texts.start)
                        .font(.title3.weight(.semibold))
                        .frame(maxWidth: 420)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityIdentifier("startButton")
                .padding(24)
                .frame(maxWidth: .infinity)
                .background(.bar)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showsSettings = true
                    } label: {
                        Label(ResearchStrings.for(model.language).settings, systemImage: "gearshape")
                    }
                    .accessibilityIdentifier("settings")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showsInfo = true
                    } label: {
                        Label(model.strings.showInfo, systemImage: "info.circle")
                    }
                    .accessibilityIdentifier("info")
                }
            }
            .navigationDestination(isPresented: $showsInfo) {
                InfoView()
            }
        }
        .sheet(isPresented: $showsSettings) {
            ResearchSettingsView()
        }
        .fullScreenCover(item: $launch) { launch in
            TestFlowView(definition: launch.definition,
                         language: launch.language,
                         pairingOrder: launch.pairingOrder,
                         participant: launch.participant,
                         onClose: { self.launch = nil })
        }
    }

    private func start() {
        nameFieldFocused = false
        launch = TestLaunch(definition: UITestSupport.definitionForSession(model.definition),
                            language: model.language,
                            pairingOrder: research.pairingOrder,
                            participant: participantName)
    }
}

/// What a session runs with, fixed when Start is tapped.
private struct TestLaunch: Identifiable {
    let id = UUID()
    let definition: TestDefinition
    let language: String
    let pairingOrder: PairingOrder
    let participant: String
}

#Preview("English") {
    StartView()
        .environment(AppModel(preferredLanguages: ["en"]))
        .environment(ResearchModel())
}

#Preview("Italian") {
    StartView()
        .environment(AppModel(preferredLanguages: ["it"]))
        .environment(ResearchModel())
}
