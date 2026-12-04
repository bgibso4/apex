/// The string literals of Swift source, for a test that holds a rule from the sources (`UnitsOnlyThroughMeasuresTests`):
/// the text of each, with the line it starts on. The pieces between interpolations are read, of one-line, `"""` and
/// raw literals, and so are the literals inside an interpolation. Comments are skipped. Escapes are kept as written,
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
        if skipsComment() || opensLiteral() { return }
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
