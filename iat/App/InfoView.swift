//
//  InfoView.swift
//  iat
//

import SwiftUI

/// What the IAT is, how the test works, the sources and the licence.
struct InfoView: View {
    @Environment(AppModel.self) private var model
    @State private var showsLicence = false

    /// The version and the build, as a saved session shows them: "2.0 (7)".
    private static var version: String {
        let info = Bundle.main.infoDictionary ?? [:]
        return "\(info["CFBundleShortVersionString"] as? String ?? "") (\(info["CFBundleVersion"] as? String ?? ""))"
    }

    var body: some View {
        let strings = model.strings
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ForEach(strings.about, id: \.self) { Text($0) }

                Text(strings.howItWorksTitle)
                    .font(.title3.bold())
                    .padding(.top, 8)
                    .accessibilityAddTraits(.isHeader)
                ForEach(strings.howItWorks, id: \.self) { Text($0) }
                Text(markdown: strings.moreInfo)

                Text(strings.referencesTitle)
                    .font(.title3.bold())
                    .padding(.top, 8)
                    .accessibilityAddTraits(.isHeader)
                ForEach(AppStrings.references) { reference in
                    Text(markdown: reference.text)
                        .font(.callout)
                        .padding(.leading, 12)
                        .overlay(alignment: .leading) {
                            Rectangle().fill(.tertiary).frame(width: 3)
                        }
                }

                Divider().padding(.vertical, 8)
                Text(markdown: strings.openSource)
                Text(markdown: strings.feedback)
                // Someone who reports a problem can say which app it was,
                // without opening a saved session to find out.
                Text("\(ResearchStrings.for(model.language).appVersion) \(Self.version)")
                    .font(.footnote)
                    .foregroundStyle(.interface(.textSecondary))
                    .accessibilityIdentifier("appVersion")
            }
            .frame(maxWidth: 700, alignment: .leading)
            .frame(maxWidth: .infinity)
            .padding(24)
        }
        .accessibilityIdentifier("infoPage")
        .navigationTitle(strings.info)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showsLicence = true
                } label: {
                    Label(strings.licence, systemImage: "doc.plaintext")
                }
                .accessibilityIdentifier("eula")
            }
        }
        .alert(strings.licenceAlertTitle, isPresented: $showsLicence) {
            Button(strings.ok) {}
        } message: {
            Text(strings.licenceAlertMessage)
        }
    }
}

extension Text {
    /// Text with inline Markdown (emphasis and links), keeping line breaks.
    init(markdown: String) {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        self.init((try? AttributedString(markdown: markdown, options: options)) ?? AttributedString(markdown))
    }
}

#Preview {
    NavigationStack { InfoView() }
        .environment(AppModel(preferredLanguages: ["en"]))
}
