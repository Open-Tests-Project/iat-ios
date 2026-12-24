//
//  ExportView.swift
//  iat
//
//  What a researcher takes off the device: all the saved sessions, or those
//  of some tests, some time points and some days, as one zip handed to the
//  system's share sheet. The app sends nothing by itself.
//

import IATCore
import SwiftUI

struct ExportView: View {
    @Environment(AppModel.self) private var model
    @Environment(ResearchModel.self) private var research
    @Environment(\.dismiss) private var dismiss

    /// The tests and the time points left out. None, until the researcher
    /// takes one away. The empty text is a session with no time point.
    @State private var testsLeftOut: Set<String> = []
    @State private var timePointsLeftOut: Set<String> = []
    @State private var someDays = false
    @State private var firstDay = Date()
    @State private var lastDay = Date()
    @State private var exported: ExportedZip?
    @State private var failed = false

    private struct ExportedZip: Identifiable {
        let id = UUID()
        let url: URL
    }

    private struct Choice: Identifiable {
        let id: String
        let name: String
        let sessions: Int
    }

    /// The tests that have saved sessions, by name.
    private var tests: [Choice] {
        Dictionary(grouping: research.sessions, by: \.test.id)
            .map { Choice(id: $0.key, name: $0.value[0].test.name, sessions: $0.value.count) }
            .sorted { ($0.name, $0.id) < ($1.name, $1.id) }
    }

    /// The time points that saved sessions have, with "none" first.
    private func timePoints(none: String) -> [Choice] {
        Dictionary(grouping: research.sessions, by: { $0.timePoint ?? "" })
            .map { Choice(id: $0.key, name: $0.key.isEmpty ? none : $0.key, sessions: $0.value.count) }
            .sorted { ($0.id.isEmpty ? 0 : 1, $0.id) < ($1.id.isEmpty ? 0 : 1, $1.id) }
    }

    /// The days that have saved sessions, the first and the last.
    private var days: ClosedRange<Date> {
        let started = research.sessions.map(\.startedAt)
        let first = started.min() ?? Date()
        return first...(started.max() ?? first)
    }

    /// The selection as the choices give it. A choice that leaves nothing
    /// out gives no part, so that the export says it holds everything.
    private var selection: ExportSelection {
        var selection = ExportSelection()
        if !testsLeftOut.isEmpty {
            selection.tests = tests.map(\.id).filter { !testsLeftOut.contains($0) }
        }
        if !timePointsLeftOut.isEmpty {
            selection.timePoints = timePoints(none: "").map(\.id).filter { !timePointsLeftOut.contains($0) }
        }
        if someDays {
            let instants = ExportSelection.instants(firstDay: min(firstDay, lastDay), lastDay: max(firstDay, lastDay),
                                                    calendar: .current)
            (selection.from, selection.before) = (instants.from, instants.before)
        }
        return selection
    }

    var body: some View {
        let strings = ResearchStrings.for(model.language)
        let held = research.sessions(heldBy: selection).count
        let timePoints = timePoints(none: strings.timePointNone)
        NavigationStack {
            Form {
                if tests.count > 1 {
                    Section(strings.exportTests) {
                        ForEach(tests) { test in
                            choice(test, detail: "\(test.id) · \(test.sessions)", leftOut: $testsLeftOut)
                                .accessibilityIdentifier("exportTest-\(test.id)")
                        }
                    }
                }
                if timePoints.count > 1 {
                    Section(strings.exportTimePoints) {
                        ForEach(timePoints) { point in
                            choice(point, detail: "\(point.sessions)", leftOut: $timePointsLeftOut)
                                .accessibilityIdentifier("exportTimePoint-\(point.id)")
                        }
                    }
                }
                Section(strings.exportDays) {
                    Toggle(strings.exportSomeDays, isOn: $someDays)
                        .accessibilityIdentifier("exportSomeDays")
                    if someDays {
                        DatePicker(strings.exportFirstDay, selection: $firstDay, in: days, displayedComponents: .date)
                            .accessibilityIdentifier("exportFirstDay")
                        DatePicker(strings.exportLastDay, selection: $lastDay, in: days, displayedComponents: .date)
                            .accessibilityIdentifier("exportLastDay")
                    }
                }
                Section {
                    LabeledContent(strings.exportSessions,
                                   value: String(format: strings.exportCount, held, research.sessions.count))
                        .accessibilityIdentifier("exportCount")
                } footer: {
                    Text(held == 0 ? strings.exportNone : strings.exportAbout)
                }
            }
            .navigationTitle(strings.export)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(strings.cancel) { dismiss() }
                        .accessibilityIdentifier("cancelExport")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(strings.export, action: export)
                        .disabled(held == 0)
                        .accessibilityIdentifier("confirmExport")
                }
            }
            // When the share sheet goes, the export is done with.
            .sheet(item: $exported, onDismiss: { dismiss() }) { zip in
                ActivityView(items: [zip.url])
            }
            .alert(strings.exportFailed, isPresented: $failed) {
                Button("OK") {}
            }
        }
        .onAppear {
            firstDay = days.lowerBound
            lastDay = days.upperBound
        }
    }

    /// One test or one time point: in the export until it is switched off.
    private func choice(_ item: Choice, detail: String, leftOut: Binding<Set<String>>) -> some View {
        Toggle(isOn: Binding(
            get: { !leftOut.wrappedValue.contains(item.id) },
            set: { isIn in
                if isIn { leftOut.wrappedValue.remove(item.id) } else { leftOut.wrappedValue.insert(item.id) }
            }
        )) {
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.interface(.textSecondary))
            }
        }
    }

    private func export() {
        do {
            // Only the app, its version and its build are read from this.
            let app = SessionRecord.Environment.current(answeredWith: .touch)
            exported = ExportedZip(url: try research.exportZip(selection, app: app))
        } catch {
            failed = true
        }
    }
}
