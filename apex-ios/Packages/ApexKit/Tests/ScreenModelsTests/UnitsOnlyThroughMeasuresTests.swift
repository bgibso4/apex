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
                for piece in LiteralScanner.literals(in: source) where Self.saysAUnit(piece.text) {
                    written.append("\(file):\(piece.line)")
                }
            }
        }

        #expect(written == [], "write the unit through Measures (weightUnit, weightWithUnit, distanceUnit …)")
    }

    /// The scanner itself: every literal's text is found, a comment's is not.
    @Test func theScanReadsEveryLiteralAndNoComment() {
        #expect(Self.texts(#"Text("lb") // in kg"#) == ["lb"])
        #expect(Self.texts(#"Text("\(w) \(isKg ? "kg" : "lb")")"#) == ["", " ", "kg", "lb", ""])
        #expect(
            Self.texts("let a = \"\"\"\n    Your squat is 100 lb.\n    \"\"\"") == ["\n    Your squat is 100 lb.\n    "]
        )
        #expect(Self.texts(##"let b = #"say "lb" here"#"##) == [#"say "lb" here"#])
        #expect(Self.texts(#"/* "lb" */ let c = "ok", d = "\"lb\"""#) == ["ok", #"\"lb\""#])
        #expect(Self.texts(#"#if DEBUG units.kg"#).isEmpty)
    }

    @Test func theScanFindsAUnitInAnyCaseAfterANumberOrNot() {
        let said = ["100 lb", "100lb", "+5kg", "Lb", "KM", "min/mi", "climb", "kilograms", "mile", "units.kg"]

        #expect(said.filter(Self.saysAUnit) == ["100 lb", "100lb", "+5kg", "Lb", "KM", "min/mi"])
    }

    private static func saysAUnit(_ text: String) -> Bool { text.firstMatch(of: unit) != nil }

    private static func texts(_ source: String) -> [String] { LiteralScanner.literals(in: source).map(\.text) }
}
