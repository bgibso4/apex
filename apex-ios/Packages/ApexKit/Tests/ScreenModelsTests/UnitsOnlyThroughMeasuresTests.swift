import Foundation
import Testing

/// Every number that carries a unit goes through `Measures` (AGENTS.md, Hard rules; README "Units"): no screen and
/// no screen model writes a weight's or a distance's unit itself, so the Weight and Distance settings reach every
/// word. This holds the line from the sources: a string literal in `Screens` or `ScreenModels` that says lb, lbs,
/// kg, mi or km, in any case and after a number or not, outside `ScreenModels/Units`, fails. Every literal is read:
/// one line or many, raw, and those inside another's interpolation. Comments are not read. A unit built from pieces
/// (`"l" + "b"`) is not seen. A set's meters are no setting's, and are not looked for.
struct UnitsOnlyThroughMeasuresTests {
    /// `Packages/ApexKit/Sources`, three folders up from this file and one down.
    private static let sources = (1...3)
        .reduce(URL(filePath: #filePath)) { url, _ in url.deletingLastPathComponent() }
        .appending(path: "Sources")

    /// The one place that writes them.
    private static let measures = "ScreenModels/Units/"

    /// A unit as a word of its own: "lb" in "100 lb", "100lb", "Lb" or "min/mi", never in "climb" or `.kg`.
    private static let unit = #/(?:^|[^A-Za-z_.])(?:lb|lbs|kg|mi|km)(?![A-Za-z0-9_])/#.ignoresCase()

    @Test func noScreenWritesAUnitItself() throws {
        var written: [String] = []
        for folder in ["Screens", "ScreenModels"] {
            let walker = try #require(FileManager.default.enumerator(atPath: Self.sources.appending(path: folder).path))
            for case let path as String in walker where path.hasSuffix(".swift") {
                let file = "\(folder)/\(path)"
                guard !file.hasPrefix(Self.measures) else { continue }
                let source = try String(contentsOf: Self.sources.appending(path: file), encoding: .utf8)
                do {
                    for piece in try LiteralScanner.literals(in: source) where Self.saysAUnit(piece.text) {
                        written.append("\(file):\(piece.line)")
                    }
                } catch let unfinished as LiteralScanner.Unfinished {
                    written.append("\(file):\(unfinished.line) not read to its end")
                }
            }
        }

        #expect(written == [], "write the unit through Measures (weightUnit, weightWithUnit, distanceUnit …)")
    }

    /// The scanner itself: every literal's text is found, a comment's is not.
    @Test func theScanReadsEveryLiteralAndNoComment() throws {
        #expect(try Self.texts(#"Text("lb") // in kg"#) == ["lb"])
        #expect(try Self.texts(#"Text("\(w) \(isKg ? "kg" : "lb")")"#) == ["", " ", "kg", "lb", ""])
        #expect(
            try Self.texts("let a = \"\"\"\n    Your squat is 100 lb.\n    \"\"\"") == [
                "\n    Your squat is 100 lb.\n    "
            ]
        )
        #expect(try Self.texts(##"let b = #"say "lb" here"#"##) == [#"say "lb" here"#])
        #expect(try Self.texts(#"/* "lb" */ let c = "ok", d = "\"lb\"""#) == ["ok", #"\"lb\""#])
        #expect(try Self.texts(#"#if DEBUG units.kg"#).isEmpty)
    }

    /// A regex literal is read as one, never as the start of a comment: `\/\//` ends ResourceLink's scheme
    /// pattern, and what follows it on the line is still code. A `/` that divides opens none.
    @Test func theScanReadsARegexLiteral() throws {
        #expect(try Self.texts(#"a.replacing(/^[a-z]+:\/\//, with: "kg")"#) == [#"^[a-z]+:\/\/"#, "kg"])
        #expect(try Self.texts(##"let r = #/x//y/#; let k = "kg""##) == ["x//y", "kg"])
        #expect(try Self.texts(#"let x = a / b // "lb""#).isEmpty)
        #expect(try Self.texts(#"let y = a/b; let z = (c)/2; let k = "kg""#) == ["kg"])
        #expect(try Self.texts(#"return /a:\/\//; let k = "kg""#) == [#"a:\/\/"#, "kg"])
    }

    /// A `\` continuing a line in a `"""` block still ends it: the literal after it is on its own line.
    @Test func aLineContinuationKeepsTheLinesCounted() throws {
        let source = "let a = \"\"\"\n    one \\\n    two\n    \"\"\"\nlet b = \"kg\""
        #expect(try LiteralScanner.literals(in: source).map(\.line) == [1, 5])
    }

    /// Source that ends inside a literal or an interpolation was misread: it throws, so the scan fails.
    @Test func aMisParseFailsTheScan() {
        #expect(throws: LiteralScanner.Unfinished(line: 1)) {
            try LiteralScanner.literals(in: #"let a = "never closed"#)
        }
        #expect(throws: LiteralScanner.Unfinished.self) { try LiteralScanner.literals(in: #"let a = "\(b"#) }
    }

    @Test func theScanFindsAUnitInAnyCaseAfterANumberOrNot() {
        let said = ["100 lb", "100lb", "+5kg", "Lb", "KM", "min/mi", "climb", "kilograms", "mile", "units.kg"]

        #expect(said.filter(Self.saysAUnit) == ["100 lb", "100lb", "+5kg", "Lb", "KM", "min/mi"])
    }

    private static func saysAUnit(_ text: String) -> Bool { text.firstMatch(of: unit) != nil }

    private static func texts(_ source: String) throws -> [String] {
        try LiteralScanner.literals(in: source).map(\.text)
    }
}
