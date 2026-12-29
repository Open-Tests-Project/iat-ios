import Foundation

/// The codebook of the exported files: one entry for every column, saying
/// what it holds. It is exported next to the data, so that a data set can be
/// read and archived without the app's documentation at hand.
extension SessionRecord {
    public struct CodebookEntry: Sendable, Equatable {
        public enum File: String, Sendable { case trials, sessions }
        public enum Kind: String, Sendable {
            case text
            case integer
            /// A decimal number with a dot.
            case number
            /// 1 for yes, 0 for no.
            case flag
            /// ISO 8601 in UTC with milliseconds.
            case timestamp
        }
        public var file: File
        public var column: String
        public var kind: Kind
        public var description: String
    }

    public static let codebookColumns = ["file", "column", "type", "description"]

    private static let shared: [String: (CodebookEntry.Kind, String)] = [
        "session_id": (.text, "Identifier of the session (a UUID). The same in the trials file and in the sessions file."),
        "participant": (.text, "The participant code the researcher typed. May be empty."),
        "test_id": (.text, "Identifier of the test that was given."),
        "test_version": (.text, "Version of the test that was given."),
        "language": (.text, "Language the test was given in, as a language code (en, it)."),
        "started_at": (.timestamp, "When the session started: ISO 8601, UTC, with milliseconds."),
        "reference_pairing_first": (.flag, "1 when the first scored block paired the reference target with the reference attribute, 0 when it showed the reversed pairing first."),
        "errors": (.integer, "Wrong responses. In the trials file: before the correct response of this trial. In the sessions file: in the whole session, all blocks."),
        "time_point": (.text, "The researcher's label for when in the study the session took place (for example before, after, 2). Empty when none was set."),
        "response_input": (.text, "What the participant answered with: touch (the two buttons on the screen) or keyboard (two keys of a hardware keyboard)."),
    ]

    private static let trialsOnly: [String: (CodebookEntry.Kind, String)] = [
        "block": (.integer, "Number of the block, from 1."),
        "block_scored": (.flag, "1 when the block counts for the score."),
        "block_left": (.text, "Identifiers of the categories shown on the left in this block, joined by +."),
        "block_right": (.text, "Identifiers of the categories shown on the right in this block, joined by +."),
        "trial": (.integer, "Position of the trial in its block, from 1."),
        "stimulus": (.text, "The word that was shown, or the name of the picture."),
        "category": (.text, "Identifier of the category the word belongs to."),
        "role": (.text, "Whether that category is a target or an attribute."),
        "correct_side": (.text, "The side of the correct response: left or right."),
        "onset_ms": (.number, "When the word appeared, in milliseconds since the first word of the session."),
        "first_latency_ms": (.number, "Milliseconds from the word's appearance to the first response, right or wrong."),
        "latency_ms": (.number, "Milliseconds from the word's appearance to the correct response, including the time taken to correct a wrong one. The score uses this latency."),
    ]

    private static let sessionsOnly: [String: (CodebookEntry.Kind, String)] = [
        "finished_at": (.timestamp, "When the session ended: ISO 8601, UTC, with milliseconds."),
        "duration_s": (.number, "Seconds from the start of the session to its end, to the nearest tenth; half a tenth rounds up."),
        "left_target": (.text, "Identifier of the target category that started on the left."),
        "left_attribute": (.text, "Identifier of the attribute category that started on the left."),
        "valid": (.flag, "1 when the session can be scored: not too many of its responses were faster than the fast limit of the scoring rules. Empty when no score could be computed (see score_error)."),
        "d_score": (.number, "The D score in the reference direction of the test: positive when the reference pairing was answered faster. Empty when the session is not valid."),
        "raw_d": (.number, "The D score as computed from the blocks, before it is turned to the reference direction: positive when the first block of each pair was answered faster."),
        "band": (.integer, "The interpretation band of d_score: 0 is the strongest association in the reference direction, the middle band is little or none, the last is the strongest in the opposite direction."),
        "scored_trials": (.integer, "Trials the score is computed from: those of the scored blocks that the scoring rules do not leave out."),
        "fast_trials": (.integer, "Trials of the scored blocks faster than the fast limit of the scoring rules."),
        "score_error": (.text, "Why no score could be computed. Empty otherwise."),
        "device_model": (.text, "Hardware identifier of the device, for example iPhone17,3."),
        "system": (.text, "Operating system of the device."),
        "system_version": (.text, "Version of the operating system."),
        "display_hz": (.number, "Highest refresh rate of the display, in Hz. One frame at this rate is the resolution of the onset times."),
        "app_version": (.text, "Version of the app."),
        "app_build": (.text, "Build number of the app."),
        "window_width": (.number, "Width of the app's window when the session started, in points on iOS and in dp on Android: a size of the layout, not millimetres. Empty when the session does not say."),
        "window_height": (.number, "Height of the app's window when the session started, in the same unit as window_width."),
        "text_scale": (.number, "The system's text size setting when the session started, as the factor it applies to ordinary body text: 1.00 when untouched. Larger text may be scaled by less. Empty when the session does not say."),
        "test_file_sha256": (.text, "SHA-256 of the file the test was loaded from, in lowercase hexadecimal. Empty for the tests that come with the app."),
        "error_rate": (.number, "Share of the trials of the scored blocks with at least one wrong response, from 0 to 1."),
        "slow_trials": (.integer, "Trials of the scored blocks slower than the upper limit of the scoring rules, which the score leaves out."),
        "mean_latency_ms": (.number, "Mean latency, in milliseconds, of the trials the score is computed from."),
        "d_odd": (.number, "D from the odd-numbered trials of each scored block, in the reference direction. With d_even, for the split-half reliability of a sample. Empty when the session is not valid."),
        "d_even": (.number, "D from the even-numbered trials of each scored block, in the reference direction. Empty when the session is not valid."),
        "measurement_version": (.integer, "The app's measurement version: a whole number the app raises only when a change touches what is measured (the timing, what is shown and where, the procedure, how an answer is taken). Sessions of one app with one number were measured in the same way, whatever the app's version. Empty when the session does not say."),
    ]

    /// One entry for every column of the two data files, in the files' order.
    public static func codebook(pairs: Int = 2) -> [CodebookEntry] {
        func entry(_ file: CodebookEntry.File, _ column: String, _ own: [String: (CodebookEntry.Kind, String)]) -> CodebookEntry {
            if column.hasPrefix("d_pair_") {
                let number = column.dropFirst("d_pair_".count)
                return CodebookEntry(file: file, column: column, kind: .number,
                                     description: "The ratio of pair \(number) of the scored blocks on its own, in the reference direction. With per-pair scoring, d_score is the mean of these. Empty when the session is not valid or the test has fewer pairs.")
            }
            guard let (kind, description) = own[column] ?? shared[column] else {
                preconditionFailure("no codebook entry for \(file.rawValue).\(column)")
            }
            return CodebookEntry(file: file, column: column, kind: kind, description: description)
        }
        return trialColumns.map { entry(.trials, $0, trialsOnly) }
            + sessionColumns(pairs: pairs).map { entry(.sessions, $0, sessionsOnly) }
    }

    /// The codebook as a CSV file, for the columns an export of these records has.
    public static func codebookCSV(for records: [SessionRecord] = []) -> String {
        csv([codebookColumns] + codebook(pairs: pairColumns(for: records)).map {
            [$0.file.rawValue, $0.column, $0.kind.rawValue, $0.description]
        })
    }
}
