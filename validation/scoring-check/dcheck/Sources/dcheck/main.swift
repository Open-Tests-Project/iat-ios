// Scores trial data with IATCore, for comparison with other software.
// Input (stdin or file): CSV with a header and the columns session,block,latency
// where block is the number of a scored block (3, 4, 6 or 7) and latency is in
// milliseconds, measured until the correct response.
// Output: session,valid,trials,fast,d_population,d_sample
import Foundation
import IATCore

let path = CommandLine.arguments.dropFirst().first
let text = try path.map { try String(contentsOfFile: $0, encoding: .utf8) }
    ?? String(decoding: FileHandle.standardInput.readDataToEndOfFile(), as: UTF8.self)

var sessions: [String: [Int: [Double]]] = [:]
var order: [String] = []
for line in text.split(whereSeparator: \.isNewline).dropFirst() {
    let fields = line.split(separator: ",", omittingEmptySubsequences: false).map(String.init)
    guard fields.count >= 3, let block = Int(fields[1]), let latency = Double(fields[2]) else {
        fatalError("unreadable line: \(line)")
    }
    if sessions[fields[0]] == nil { order.append(fields[0]) }
    sessions[fields[0], default: [:]][block, default: []].append(latency)
}

// The scoring rules of the bundled Gender-Career test, as the app uses them.
let definition = try TestDefinition.bundled("gender-career")
var population = definition.scoring
population.standardDeviation = .population
var sample = definition.scoring
sample.standardDeviation = .sample
FileHandle.standardError.write(Data("rules of \(definition.id) \(definition.version): pairs \(definition.scoring.pairs), drop above \(definition.scoring.dropAboveMs), fast below \(definition.scoring.fastBelowMs), max fast \(definition.scoring.maxFastProportion), standard deviation \(definition.scoring.standardDeviation.rawValue)\n".utf8))

func format(_ value: Double?) -> String { value.map { String(format: "%.10f", $0) } ?? "NA" }

print("session,valid,trials,fast,d_population,d_sample")
for id in order {
    let latencies = sessions[id]!
    do {
        let a = try DScore.compute(latencies: latencies, rules: population)
        let b = try DScore.compute(latencies: latencies, rules: sample)
        print("\(id),\(a.isValid ? 1 : 0),\(a.trialCount),\(a.fastCount),\(format(a.rawD)),\(format(b.rawD))")
    } catch {
        print("\(id),error,NA,NA,NA,NA")
    }
}
