import Foundation
import Testing

/// Every number that carries a unit goes through `Measures` (AGENTS.md, Hard rules; README "Units"): no screen and
/// no screen model writes a weight's or a distance's unit itself, so the Weight and Distance settings reach every
/// word. This holds the line from the sources: a string literal in `Screens` or `ScreenModels` that says lb, lbs,
/// kg, mi or km, outside `ScreenModels/Units`, fails. Comments are not read. A set's meters are no setting's, and are
/// not looked for.
struct UnitsOnlyThroughMeasuresTests {
    /// `Packages/ApexKit/Sources`, three folders up from this file and one down.
    private static let sources = (1...3)
        .reduce(URL(filePath: #filePath)) { url, _ in url.deletingLastPathComponent() }
        .appending(path: "Sources")

    /// The one place that writes them.
    private static let measures = "ScreenModels/Units/"

    /// A unit as a word of its own: "lb" in "100 lb" or "min/mi", never in "climb" or `.kg`.
    private static let unit = #/(?:^|[^A-Za-z0-9_.])(?:lb|lbs|kg|mi|km)(?![A-Za-z0-9_])/#

    @Test func noScreenWritesAUnitItself() throws {
        var written: [String] = []
        for folder in ["Screens", "ScreenModels"] {
            let walker = try #require(FileManager.default.enumerator(atPath: Self.sources.appending(path: folder).path))
            for case let path as String in walker where path.hasSuffix(".swift") {
                let file = "\(folder)/\(path)"
                guard !file.hasPrefix(Self.measures) else { continue }
                let text = try String(contentsOf: Self.sources.appending(path: file), encoding: .utf8)
                for (index, line) in text.split(separator: "\n", omittingEmptySubsequences: false).enumerated()
                where Self.literals(in: line).contains(where: { $0.firstMatch(of: Self.unit) != nil }) {
                    written.append("\(file):\(index + 1)")
                }
            }
        }

        #expect(written == [], "write the unit through Measures (weightUnit, weightWithUnit, distanceUnit …)")
    }

    /// The scanner itself: a literal's unit is found, a comment's and a name's are not.
    @Test func theScanReadsLiteralsAlone() {
        #expect(Self.literals(in: #"Text("lb") // in kg"#) == ["lb"])
        #expect(Self.literals(in: #"let a = "\(n) min/mi", b = "climb""#) == [#"\(n) min/mi"#, "climb"])
        #expect(Self.literals(in: #"/// "100 lb" in a comment"#).isEmpty)
        #expect(Self.literals(in: #"units.kg"#).isEmpty)
        let found = ["100 lb", "min/mi", "climb", "kilograms", "mile"].filter { $0.firstMatch(of: Self.unit) != nil }
        #expect(found == ["100 lb", "min/mi"])
    }

    /// The string literals on one line of Swift, before any comment: escapes kept, so `\"` never ends one.
    static func literals(in line: Substring) -> [String] {
        var found: [String] = []
        var current: String?
        var escaped = false
        var previous: Character?
        for character in line {
            if var literal = current {
                if escaped {
                    escaped = false
                } else if character == "\\" {
                    escaped = true
                } else if character == "\"" {
                    found.append(literal)
                    current = nil
                    previous = character
                    continue
                }
                literal.append(character)
                current = literal
            } else if character == "/" && previous == "/" {
                break
            } else if character == "\"" {
                current = ""
            }
            previous = character
        }
        return found
    }
}
