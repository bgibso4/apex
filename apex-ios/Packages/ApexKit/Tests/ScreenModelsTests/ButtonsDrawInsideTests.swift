import Foundation
import Testing

/// A button takes a tap on the whole of what it draws (issue 378): its look is drawn inside it, by its style
/// (`DrawnButtonStyle`, or a named one) or its label, never by modifiers on the button after it. A button made
/// larger from outside (a frame, a padding) and then drawn or given a content shape there is not that size: Edit
/// session's Add set, a `.frame` then a `.background` on a `.plain` button, took a tap on its label alone, and the
/// live card's pills, a `.frame` then a `.contentShape` on theirs, missed taps near their ends. This holds the line
/// from the sources: in `Screens`, among a `Button`'s own modifiers (those after its arguments and closures, not
/// those inside its label or its style), none of `.background`, `.overlay`, `.glassEffect` or `.contentShape` comes
/// after a `.frame` or a `.padding`. One with no frame before it draws on the button's own bounds (the toolbar's
/// filter dot) and is let be; a padding after it is a margin. Comments are not read. A button returned by a helper
/// and drawn by its caller, a look put on a view that holds buttons, or a frame alone around a button's label (a
/// tap area claimed and nothing drawn) is not seen.
struct ButtonsDrawInsideTests {
    /// `Packages/ApexKit/Sources/Screens`, three folders up from this file and two down.
    private static let screens = (1...3)
        .reduce(URL(filePath: #filePath)) { url, _ in url.deletingLastPathComponent() }
        .appending(path: "Sources/Screens")

    /// What makes the view it is put on larger.
    private static let sizing: Set<String> = ["frame", "padding"]

    /// What draws, or claims a touch area, over the bounds of the view it is put on.
    private static let drawing: Set<String> = ["background", "overlay", "contentShape", "glassEffect"]

    @Test func noButtonIsDrawnFromOutside() throws {
        var drawnOutside: [String] = []
        let walker = try #require(FileManager.default.enumerator(atPath: Self.screens.path))
        for case let path as String in walker where path.hasSuffix(".swift") {
            let source = try String(contentsOf: Self.screens.appending(path: path), encoding: .utf8)
            for found in Self.drawnOutside(in: source) {
                drawnOutside.append("\(path):\(found.line) .\(found.modifier)")
            }
        }

        #expect(drawnOutside == [], "draw the button's look inside it: .buttonStyle(DrawnButtonStyle { … })")
    }

    /// The scanner itself: a look on the button is found, one inside its label or its style is not.
    @Test func theScanFindsALookOnTheButtonAndNoneInsideIt() {
        // Edit session's Add set before the fix.
        #expect(
            Self.modifiers(
                """
                Button("Add set", systemImage: "plus", action: action)
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity, minHeight: Self.height)
                    .background(Tokens.Color.accentTint, in: RoundedRectangle(cornerRadius: Tokens.Radius.card))
                """) == ["background"])
        // A trailing closure, then the chain at the button's own indent (the Program review's "and N more").
        #expect(
            Self.modifiers(
                """
                Button("and 2 more") {
                    open()
                }
                .buttonStyle(.plain)
                .padding(.vertical, 6)
                .contentShape(Rectangle())
                Text("next")
                    .frame(height: 4)
                    .background(.red)
                """) == ["contentShape"])
        // Inside the label and inside the style: the button's own.
        #expect(
            Self.modifiers(
                """
                Button { open() } label: {
                    row
                        .background(.red)
                        .contentShape(.rect)
                }
                .buttonStyle(
                    DrawnButtonStyle { label in
                        label.background(.red, in: .capsule)
                    })
                .accessibilityIdentifier("row")
                """
            ).isEmpty)
        // Drawn on the button's own bounds, with no frame before it: the toolbar's filter dot; a padding after is a
        // margin.
        #expect(
            Self.modifiers(
                """
                Button("Filter", systemImage: "slider.horizontal.3") { filter() }
                    .overlay(alignment: .topTrailing) { dot }
                    .padding(.trailing, 8)
                """
            ).isEmpty)
        // Another type whose name ends in Button is not SwiftUI's; a comment is not read.
        #expect(Self.modifiers("BinButton(title: \"x\") {}\n    .background(.red)").isEmpty)
        #expect(Self.modifiers("// Button(\"x\") {}\n//    .background(.red)").isEmpty)
    }

    private static func modifiers(_ source: String) -> [String] {
        drawnOutside(in: source).map(\.modifier)
    }

    /// Each drawing modifier put on a `Button` from outside, with its line (from 1).
    private static func drawnOutside(in source: String) -> [(line: Int, modifier: String)] {
        let lines = source.components(separatedBy: "\n").map(Self.withoutComment)
        var found: [(line: Int, modifier: String)] = []
        for (index, line) in lines.enumerated() {
            guard let start = line.firstMatch(of: Self.button) else { continue }
            // The depth of brackets from the button on: its chain is each line that starts at depth 0 with a dot.
            var depth = Self.depthChange(line[start.range.lowerBound...])
            var isLarger = false
            for (offset, next) in lines.dropFirst(index + 1).enumerated() {
                let trimmed = next.trimmingCharacters(in: .whitespaces)
                if depth == 0 {
                    guard trimmed.hasPrefix(".") else { break }
                    if let name = trimmed.firstMatch(of: Self.modifier).map({ String($0.output.1) }) {
                        if sizing.contains(name) { isLarger = true }
                        if isLarger, drawing.contains(name) { found.append((index + offset + 2, name)) }
                    }
                }
                depth += Self.depthChange(Substring(next))
            }
        }
        return found
    }

    /// SwiftUI's button: `Button(` or `Button {`, never a name that ends in it (`BinButton(`).
    private static let button = #/(?:^|[^A-Za-z0-9_])Button\s*[({]/#

    /// A modifier's name at the start of a chain's line: `.background(` gives `background`.
    private static let modifier = #/^\.([A-Za-z]+)/#

    /// How many brackets the text opens and does not close. Brackets in string literals are counted too: the
    /// sources' strings balance theirs (an interpolation's), and a test of the scanner would show one that did not.
    private static func depthChange(_ text: Substring) -> Int {
        text.reduce(0) { depth, character in
            switch character {
            case "(", "{", "[": depth + 1
            case ")", "}", "]": depth - 1
            default: depth
            }
        }
    }

    /// The line without a `//` comment, when the line is one or ends in one outside a string.
    private static func withoutComment(_ line: String) -> String {
        var inString = false
        var previous: Character = " "
        for index in line.indices {
            let character = line[index]
            if character == "\"", previous != "\\" { inString.toggle() }
            if !inString, character == "/", previous == "/" {
                return String(line[..<line.index(before: index)])
            }
            previous = character
        }
        return line
    }
}
