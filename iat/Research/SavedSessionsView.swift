//
//  SavedSessionsView.swift
//  iat
//
//  The sessions saved in research mode: look at one, export them all, delete.
//

import IATCore
import SwiftUI

struct SavedSessionsView: View {
    @Environment(AppModel.self) private var model
    @Environment(ResearchModel.self) private var research
    @State private var export: ExportedFiles?
    @State private var exportFailed = false
    @State private var confirmsDeleteAll = false

    private struct ExportedFiles: Identifiable {
        let id = UUID()
        let urls: [URL]
    }

    var body: some View {
        let strings = ResearchStrings.for(model.language)
        Group {
            if research.sessions.isEmpty {
                ContentUnavailableView(strings.noSessions, systemImage: "tray",
                                       description: Text(strings.noSessionsHint))
            } else {
                List {
                    ForEach(research.sessions) { record in
                        NavigationLink {
                            SessionDetailView(record: record)
                        } label: {
                            SessionRow(record: record, strings: strings,
                                       unknown: model.texts.unknownParticipant)
                        }
                        .accessibilityIdentifier("savedSession")
                    }
                    .onDelete { offsets in
                        research.delete(offsets.map { research.sessions[$0] })
                    }
                    let reliabilities = research.reliabilities
                    if !reliabilities.isEmpty {
                        Section {
                            ForEach(reliabilities) { item in
                                LabeledContent(String(format: strings.reliabilityRow, item.name, item.reliability.sessions),
                                               value: SessionRecord.formatted(item.reliability.spearmanBrown, decimals: 2))
                                    .accessibilityIdentifier("reliability")
                            }
                        } header: {
                            Text(strings.reliability)
                        } footer: {
                            Text(strings.reliabilityFooter)
                        }
                    }
                }
                .accessibilityIdentifier("savedSessionsList")
            }
        }
        .navigationTitle(strings.savedSessions)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button(strings.export, systemImage: "square.and.arrow.up", action: exportAll)
                    .disabled(research.sessions.isEmpty)
                    .accessibilityIdentifier("exportSessions")
                Button(strings.deleteAll, systemImage: "trash", role: .destructive) {
                    confirmsDeleteAll = true
                }
                .disabled(research.sessions.isEmpty)
                .accessibilityIdentifier("deleteAllSessions")
            }
        }
        .sheet(item: $export) { files in
            ActivityView(items: files.urls)
        }
        .alert(strings.exportFailed, isPresented: $exportFailed) {
            Button("OK") {}
        }
        .confirmationDialog(strings.deleteAllQuestion, isPresented: $confirmsDeleteAll, titleVisibility: .visible) {
            Button(strings.deleteAll, role: .destructive) { research.deleteAll() }
                .accessibilityIdentifier("confirmDeleteAllSessions")
            Button(strings.cancel, role: .cancel) {}
        } message: {
            Text(strings.deleteAllWarning)
        }
    }

    private func exportAll() {
        do {
            export = ExportedFiles(urls: try research.exportFiles())
        } catch {
            exportFailed = true
        }
    }
}

private struct SessionRow: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let record: SessionRecord
    let strings: ResearchStrings
    let unknown: String

    var body: some View {
        // The score goes under the details at the largest text sizes.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
        layout {
            VStack(alignment: .leading, spacing: 2) {
                Text(record.participant.isEmpty ? unknown : record.participant)
                    .font(.headline)
                Text(record.test.name)
                    .font(.subheadline)
                Text(record.startedAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if !typeSize.isAccessibilitySize { Spacer() }
            Text(record.formattedScore ?? (record.score == nil ? strings.notScored : strings.notValid))
                .font(.body.monospacedDigit())
                .foregroundStyle(record.formattedScore == nil ? .secondary : .primary)
                .fixedSize()
        }
        .accessibilityElement(children: .combine)
    }
}

struct SessionDetailView: View {
    @Environment(AppModel.self) private var model
    let record: SessionRecord

    var body: some View {
        let strings = ResearchStrings.for(model.language)
        let environment = record.environment
        List {
            Section {
                LabeledContent(strings.participant,
                               value: record.participant.isEmpty ? model.texts.unknownParticipant : record.participant)
                LabeledContent(strings.test, value: record.test.name)
                LabeledContent(strings.language, value: record.test.language)
                LabeledContent(strings.started,
                               value: record.startedAt.formatted(date: .abbreviated, time: .standard))
                LabeledContent(strings.duration,
                               value: Duration.seconds(record.durationSeconds.rounded())
                                   .formatted(.time(pattern: .minuteSecond)))
                LabeledContent(strings.firstPairing, value: firstPairing)
                if let timePoint = record.timePoint {
                    LabeledContent(strings.timePoint, value: timePoint)
                }
                LabeledContent(strings.answers,
                               value: record.environment.input == .keyboard ? strings.answersKeyboard : strings.answersTouch)
            }
            Section {
                LabeledContent(strings.score,
                               value: record.formattedScore ?? (record.score == nil ? strings.notScored : strings.notValid))
                if let score = record.score {
                    LabeledContent(strings.scoredTrials, value: "\(score.trialCount)")
                    LabeledContent(strings.fastTrials, value: "\(score.fastCount)")
                }
                LabeledContent(strings.errors, value: "\(record.errorCount)")
                let quality = record.quality
                if let rate = quality.errorRate {
                    LabeledContent(strings.errorTrials, value: rate.formatted(.percent.precision(.fractionLength(1))))
                }
                if let mean = quality.meanLatencyMs {
                    LabeledContent(strings.meanLatency, value: "\(Int(mean.rounded())) ms")
                }
                if let odd = quality.dOdd, let even = quality.dEven {
                    LabeledContent(strings.halves,
                                   value: SessionRecord.formatted(odd, decimals: 3) + ", " + SessionRecord.formatted(even, decimals: 3))
                }
            }
            Section {
                LabeledContent(strings.device, value: environment.deviceModel)
                LabeledContent(environment.system, value: environment.systemVersion)
                if let hz = environment.displayHz {
                    LabeledContent("Display", value: "\(Int(hz)) Hz")
                }
                LabeledContent(strings.appVersion, value: "\(environment.appVersion) (\(environment.appBuild))")
            }
        }
        .navigationTitle(strings.session)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// The pairing of the first combined blocks, with the labels as the participant saw them.
    private var firstPairing: String {
        guard let block = record.blocks.first(where: \.isScored),
              let definition = model.tests.first(where: { $0.id == record.test.id }) else {
            return record.referencePairingFirst ? "reference" : "reversed"
        }
        let side = block.left.contains(record.test.reference.target) ? block.left : block.right
        return side.map { definition.category($0)?.label[record.test.language] ?? $0 }.joined(separator: " + ")
    }
}

/// The system share sheet, for saving the exported files or sending them on.
struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
