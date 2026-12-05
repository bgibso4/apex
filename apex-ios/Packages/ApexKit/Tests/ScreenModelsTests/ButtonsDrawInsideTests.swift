import Foundation
import Testing

/// A button takes a tap on the whole of what it draws (issue 378): its look is drawn inside it, by its style
/// (`DrawnButtonStyle`, or a named one) or its label, never by modifiers on the button after it. A button made
/// larger from outside (a frame, a padding) and then drawn or given a content shape there is not that size: Edit
/// session's Add set, a `.frame` then a `.background` on a `.plain` button, took a tap on its label alone, and the
/// live card's pills, a `.frame` then a `.contentShape` on theirs, missed taps near their ends. This holds the line
/// from the sources: in `Screens`, among a `Button`'s own modifiers (those after its arguments and closures, not
/// those inside its label or its style, on its own line or the lines after), none of `.background`, `.overlay`,
/// `.border`, `.glassEffect` or `.contentShape` comes after a `.frame` or a `.padding`. One with no frame before it
/// draws on the button's own bounds (the toolbar's filter dot) and is let be; a padding after it is a margin.
/// Comments are not read. Not seen: a button returned by a helper and drawn by its caller, a look put on a view that
/// holds buttons, a modifier of our own that draws (`.editFieldLook()`), a `Menu`'s or a `NavigationLink`'s chain, a
/// chain broken by `#if`, and a frame alone around a button's label (a tap area claimed and nothing drawn: Undo and
/// History filter's Reset were, fixed by reading).
struct ButtonsDrawInsideTests {
    /// `Packages/ApexKit/Sources/Screens`, three folders up from this file and two down.
    private static let screens = (1...3)
        .reduce(URL(filePath: #filePath)) { url, _ in url.deletingLastPathComponent() }
        .appending(path: "Sources/Screens")

    /// What makes the view it is put on larger.
    private static let sizing: Set<String> = ["frame", "padding"]

    /// What draws, or claims a touch area, over the bounds of the view it is put on.
    private static let drawing: Set<String> = ["background", "overlay", "border", "contentShape", "glassEffect"]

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

    /// The scanner reads a chain wherever it is written: on the button's line, or two modifiers to a line.
    @Test func theScanReadsAChainOnOneLine() {
        // A chain on the button's own line, and two modifiers on one line.
        #expect(Self.modifiers(#"Button("x", action: a).frame(height: 40).background(.red)"#) == ["background"])
        #expect(
            Self.modifiers(
                """
                Button("x") { a() }
                    .padding(8).border(.red)
                """) == ["border"])
        // A button that is another's argument ends with it.
        #expect(Self.modifiers(#"row(Button("x") { a() }).frame(height: 40).background(.red)"#).isEmpty)
    }

    private static func modifiers(_ source: String) -> [String] {
        drawnOutside(in: source).map(\.modifier)
    }

    /// Each drawing modifier put on a `Button` from outside, with its line (from 1).
    private static func drawnOutside(in source: String) -> [(line: Int, modifier: String)] {
        let lines = source.components(separatedBy: "\n").map(Self.withoutComment)
        var found: [(line: Int, modifier: String)] = []
        for (index, line) in lines.enumerated() {
            guard let start = line.firstMatch(of: Self.button)?.output.1.startIndex else { continue }
            let chain = [line[start...]] + lines.dropFirst(index + 1).map { Substring($0) }
            var isLarger = false
            for (offset, name) in Self.ownModifiers(chain) {
                if sizing.contains(name) { isLarger = true }
                if isLarger, drawing.contains(name) { found.append((index + offset + 1, name)) }
            }
        }
        return found
    }

    /// The button's own modifiers, each with the line of `chain` it is on: from the button on, the `.name(` at
    /// bracket depth 0, on its own line after its arguments and on each next line that starts at depth 0 with a dot.
    /// A bracket closed past the button makes it another's argument, and its chain ends there.
    private static func ownModifiers(_ chain: [Substring]) -> [(offset: Int, name: String)] {
        var depth = 0
        var names: [(offset: Int, name: String)] = []
        for (offset, text) in chain.enumerated() {
            if offset > 0, depth == 0, !text.trimmingCharacters(in: .whitespaces).hasPrefix(".") { break }
            for place in text.indices {
                let character = text[place]
                if "({[".contains(character) {
                    depth += 1
                } else if ")}]".contains(character) {
                    depth -= 1
                } else if character == ".", depth == 0, let name = text[place...].firstMatch(of: Self.modifier) {
                    names.append((offset, String(name.output.1)))
                }
            }
            if depth < 0 { break }
        }
        return names
    }

    /// SwiftUI's button: `Button(` or `Button {`, never a name that ends in it (`BinButton(`).
    private static let button = #/(?:^|[^A-Za-z0-9_])(Button)\s*[({]/#

    /// A modifier's name where it starts: `.background(` gives `background`; `.red` in an argument is not one.
    private static let modifier = #/^\.([A-Za-z]+)\s*[({]/#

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
