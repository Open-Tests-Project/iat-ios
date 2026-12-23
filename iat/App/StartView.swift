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
    @State private var missesKeyboard = false
    @FocusState private var nameFieldFocused: Bool

    var body: some View {
        let texts = model.texts
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(texts.testType)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.readableSecondary)
                            .textCase(.uppercase)
                        Text(texts.title)
                            .font(.largeTitle.bold())
                            .accessibilityAddTraits(.isHeader)
                        if let about = texts.about {
                            Text(about)
                                .foregroundStyle(.readableSecondary)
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
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 10))
                            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color(uiColor: .separator)))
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
            .toolbarBackground(.visible, for: .navigationBar)
            .hardTopScrollEdge()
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
                         responseInput: launch.responseInput,
                         onClose: { self.launch = nil })
        }
        .alert(ResearchStrings.for(model.language).noKeyboard, isPresented: $missesKeyboard) {
            Button("OK") {}
        } message: {
            Text(ResearchStrings.for(model.language).noKeyboardMessage)
        }
    }

    private func start() {
        nameFieldFocused = false
        // Without a keyboard nobody could answer, and a session cannot be left half-way through a block.
        guard research.responseInput == .touch || HardwareKeyboard.isConnected else {
            missesKeyboard = true
            return
        }
        launch = TestLaunch(definition: UITestSupport.definitionForSession(model.definition),
                            language: model.language,
                            pairingOrder: research.pairingOrder,
                            participant: participantName,
                            responseInput: research.responseInput)
    }
}

/// What a session runs with, fixed when Start is tapped.
private struct TestLaunch: Identifiable {
    let id = UUID()
    let definition: TestDefinition
    let language: String
    let pairingOrder: PairingOrder
    let participant: String
    let responseInput: SessionRecord.ResponseInput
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

extension View {
    /// Content that scrolls under the toolbar fades out behind a hard edge
    /// instead of showing through the glass buttons (iOS 26 and later; earlier
    /// versions draw the bar background).
    @ViewBuilder
    func hardTopScrollEdge() -> some View {
        if #available(iOS 26, *) {
            scrollEdgeEffectStyle(.hard, for: .top)
        } else {
            self
        }
    }
}

extension ShapeStyle where Self == Color {
    /// Like `.secondary`, but dark enough for a 4.5:1 contrast on the
    /// background in light and dark mode.
    static var readableSecondary: Color {
        Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(white: 0.74, alpha: 1) : UIColor(white: 0.36, alpha: 1)
        })
    }
}
