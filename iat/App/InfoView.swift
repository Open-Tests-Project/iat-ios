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
                Text(strings.about)
                // What the chosen test measures, in the words of its file.
                if let about = model.texts.about { Text(about) }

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
                ForEach(strings.references, id: \.self) { reference in
                    Text(markdown: reference)
                        .font(.callout)
                        .padding(.leading, 12)
                        .overlay(alignment: .leading) {
                            Rectangle().fill(.tertiary).frame(width: 3)
                        }
                }

                Divider().padding(.vertical, 8)
                Text(markdown: strings.openSource)
                Text(markdown: strings.feedback)
                Text(markdown: strings.contact)
                    .accessibilityIdentifier("contact")
                ProjectLine(text: strings.partOfProject)
                // Someone who reports a problem can say which app it was,
                // without opening a saved session to find out.
                Text("\(AppStrings.for(model.language).appVersion) \(Self.version)")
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
        .alert(strings.licenceTitle, isPresented: $showsLicence) {
            Button(strings.ok) {}
        } message: {
            Text(strings.licenceText)
        }
    }
}

/// What shows that the app is one of a family: the project's picture and its
/// name, small, as in the project's other apps. The whole line is the link: a
/// link inside a text this small would be too low to touch.
private struct ProjectLine: View {
    /// The line in Markdown, with one link.
    let text: String

    var body: some View {
        let line = AttributedString(inlineMarkdown: text)
        if let address = line.runs.lazy.compactMap(\.link).first {
            Link(destination: address) {
                HStack(spacing: 8) {
                    ProjectMark()
                    Text(Self.withoutLinks(line))
                }
                .font(.footnote)
                .foregroundStyle(.interface(.textSecondary))
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .accessibilityIdentifier("partOfProject")
        }
    }

    /// The same words, with the name in the accent and no link of its own.
    private static func withoutLinks(_ line: AttributedString) -> AttributedString {
        var plain = line
        for run in line.runs where run.link != nil {
            plain[run.range].link = nil
            plain[run.range].foregroundColor = .accentColor
        }
        return plain
    }
}

/// The project's picture: maroon above, the white band, navy below, with the
/// measures of the picture itself (the band from 38.25% to 49% of the height).
/// It grows with the text beside it.
private struct ProjectMark: View {
    @ScaledMetric(relativeTo: .footnote) private var side: CGFloat = 18
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        VStack(spacing: 0) {
            Color(uiColor: Design.projectMark.top).frame(height: side * 0.3825)
            Color(uiColor: Design.projectMark.band).frame(height: side * (0.49 - 0.3825))
            Color(uiColor: Design.projectMark.ground)
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: side * 0.22, style: .continuous))
        // A hairline, so that the navy holds on a dark page.
        .overlay {
            RoundedRectangle(cornerRadius: side * 0.22, style: .continuous)
                .strokeBorder(.interface(.border), lineWidth: 1 / displayScale)
        }
        .accessibilityHidden(true)
    }
}

extension Text {
    /// Text with inline Markdown (emphasis and links), keeping line breaks.
    init(markdown: String) {
        self.init(AttributedString(inlineMarkdown: markdown))
    }
}

private extension AttributedString {
    init(inlineMarkdown text: String) {
        let options = MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        self = (try? AttributedString(markdown: text, options: options)) ?? AttributedString(text)
    }
}

#Preview {
    NavigationStack { InfoView() }
        .environment(AppModel(preferredLanguages: ["en"]))
}
