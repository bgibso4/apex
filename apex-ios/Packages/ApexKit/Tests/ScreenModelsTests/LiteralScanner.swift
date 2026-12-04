/// The string literals of Swift source, for a test that holds a rule from the sources (`UnitsOnlyThroughMeasuresTests`):
/// the text of each, with the line it starts on. The pieces between interpolations are read, of one-line, `"""` and
/// raw literals, and so are the literals inside an interpolation, and regex literals (`/…/`, `#/…/#`) whole. Comments
/// are skipped. Escapes are kept as written,
/// so `\"` never ends a literal. Source that ends inside a literal or an interpolation was not read as Swift is, so
/// it throws: a mis-parse fails the test that reads it, never passes it.
struct LiteralScanner {
    /// The source ended inside a literal or an interpolation opened on `line`.
    struct Unfinished: Error, Equatable {
        let line: Int
    }

    /// Where the scanner is: in code (its open parentheses counted, to find where an interpolation ends), or in a
    /// literal (its `#`s, and whether it is a `"""` block).
    private enum Context {
        case code(parentheses: Int)
        case literal(hashes: Int, isBlock: Bool)
    }

    private let characters: [Character]
    private var stack: [Context] = [.code(parentheses: 0)]
    private var index = 0
    private var line = 1
    private var text = ""
    private var start = 1
    private var found: [(line: Int, text: String)] = []

    static func literals(in source: String) throws -> [(line: Int, text: String)] {
        var scanner = Self(characters: Array(source))
        while scanner.index < scanner.characters.count {
            switch scanner.stack[scanner.stack.count - 1] {
            case .code(let parentheses): scanner.stepInCode(parentheses: parentheses)
            case .literal(let hashes, let isBlock): scanner.stepInLiteral(hashes: hashes, isBlock: isBlock)
            }
        }
        guard scanner.stack.count == 1 else { throw Unfinished(line: scanner.start) }
        return scanner.found
    }

    private init(characters: [Character]) { self.characters = characters }

    private mutating func stepInCode(parentheses: Int) {
        if skipsComment() || readsRegex() || opensLiteral() { return }
        let character = characters[index]
        index += 1
        if character == ")" && parentheses == 0 && stack.count > 1 {
            // The end of an interpolation: back in its literal, a new piece.
            stack.removeLast()
            (text, start) = ("", line)
            return
        }
        if character == "(" { stack[stack.count - 1] = .code(parentheses: parentheses + 1) }
        if character == ")" { stack[stack.count - 1] = .code(parentheses: parentheses - 1) }
        if character == "\n" { line += 1 }
    }

    private mutating func stepInLiteral(hashes: Int, isBlock: Bool) {
        let escape = "\\" + String(repeating: "#", count: hashes)
        let close = (isBlock ? "\"\"\"" : "\"") + String(repeating: "#", count: hashes)
        if starts(escape, at: index), index + escape.count < characters.count {
            let after = index + escape.count
            if characters[after] == "(" {
                found.append((start, text))
                stack.append(.code(parentheses: 0))
            } else {
                // A `\` ending a line in a `"""` block continues it: the line still ends here.
                if characters[after] == "\n" { line += 1 }
                text += String(characters[index...after])
            }
            index = after + 1
        } else if starts(close, at: index) {
            found.append((start, text))
            stack.removeLast()
            index += close.count
        } else {
            if characters[index] == "\n" { line += 1 }
            text.append(characters[index])
            index += 1
        }
    }

    /// Past a `//` or `/* */` comment, if one starts here.
    private mutating func skipsComment() -> Bool {
        let end: Int
        if starts("//", at: index) {
            end = characters[index...].firstIndex(of: "\n") ?? characters.count
        } else if starts("/*", at: index) {
            end = (index + 2..<characters.count).first { starts("*/", at: $0) }.map { $0 + 2 } ?? characters.count
        } else {
            return false
        }
        line += characters[index..<end].filter { $0 == "\n" }.count
        index = end
        return true
    }

    /// Past a regex literal, if one starts here, kept as a literal: `#/…/#` (any `#`s, across lines), or a bare `/…/`
    /// on one line where a value may start (not after a name, a number or a closing bracket, so `a/b` divides, but after a
    /// keyword such as `return`) and
    /// not before a space (`a / b`). Its escapes are kept as written, so `\/` never ends it; a bare one with no end on
    /// its line was a division.
    private mutating func readsRegex() -> Bool {
        let hashes = characters[index...].prefix { $0 == "#" }.count
        let open = index + hashes
        guard open + 1 < characters.count, characters[open] == "/" else { return false }
        if hashes == 0 {
            let before = characters[..<index].last { $0 != " " && $0 != "\t" }
            if let before, before.isNumber || "_)]}\"".contains(before) { return false }
            if let before, before.isLetter, !Self.valueKeywords.contains(wordBefore()) { return false }
            if characters[open + 1].isWhitespace { return false }
        }
        let close = "/" + String(repeating: "#", count: hashes)
        var end = open + 1
        while end < characters.count, !starts(close, at: end) {
            if hashes == 0 && characters[end] == "\n" { return false }
            end += characters[end] == "\\" ? 2 : 1
        }
        guard end < characters.count else { return false }
        found.append((line, String(characters[open + 1..<end])))
        line += characters[index..<end].filter { $0 == "\n" }.count
        index = end + close.count
        return true
    }

    /// Words after which a value starts, so a `/` there opens a regex (`return /a/`); after any other name it divides.
    private static let valueKeywords: Set<String> = [
        "return", "case", "try", "await", "throw", "in", "where", "if", "guard", "while", "else", "switch", "is", "as",
    ]

    /// The word that ends just before `index`, past spaces.
    private func wordBefore() -> String {
        var end = index
        while end > 0, characters[end - 1] == " " || characters[end - 1] == "\t" { end -= 1 }
        var start = end
        while start > 0, characters[start - 1].isLetter { start -= 1 }
        return String(characters[start..<end])
    }

    /// Into a literal, if one opens here: `"`, `"""`, or either after `#`s. A `#` that opens none (`#if`) is passed.
    private mutating func opensLiteral() -> Bool {
        guard characters[index] == "#" || characters[index] == "\"" else { return false }
        let hashes = characters[index...].prefix { $0 == "#" }.count
        guard index + hashes < characters.count, characters[index + hashes] == "\"" else {
            index += max(hashes, 1)
            return true
        }
        let isBlock = starts("\"\"\"", at: index + hashes)
        stack.append(.literal(hashes: hashes, isBlock: isBlock))
        index += hashes + (isBlock ? 3 : 1)
        (text, start) = ("", line)
        return true
    }

    private func starts(_ word: String, at position: Int) -> Bool {
        let wanted = Array(word)
        return position + wanted.count <= characters.count
            && Array(characters[position..<position + wanted.count]) == wanted
    }
}
