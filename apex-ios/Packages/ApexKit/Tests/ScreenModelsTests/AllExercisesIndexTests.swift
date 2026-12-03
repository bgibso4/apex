import ScreenModels
import Testing

/// All exercises' A–Z index jumps when touched, and follows a finger dragged down it, as Contacts' does (Ben,
/// 2026-12-03, decisions page card 30): which letter is under the finger, and which section that letter scrolls to.
struct AllExercisesIndexTests {
    private static let pitch = 14.0

    private static func sections(_ letters: String) -> [String] {
        letters.map(String.init)
    }

    @Test func theLetterUnderTheFingerIsItsLine() {
        #expect(AllExercisesPage.letter(at: 0, pitch: Self.pitch) == "A")
        #expect(AllExercisesPage.letter(at: 13.9, pitch: Self.pitch) == "A")
        #expect(AllExercisesPage.letter(at: 14, pitch: Self.pitch) == "B")
        #expect(AllExercisesPage.letter(at: 25 * 14 + 2, pitch: Self.pitch) == "Z")
        #expect(AllExercisesPage.letter(at: 26 * 14 + 2, pitch: Self.pitch) == "#")
    }

    /// A drag past either end stays on the end's letter.
    @Test func aFingerPastAnEndIsOnItsLetter() {
        #expect(AllExercisesPage.letter(at: -30, pitch: Self.pitch) == "A")
        #expect(AllExercisesPage.letter(at: 900, pitch: Self.pitch) == "#")
    }

    /// A letter with a section goes to it; one with none goes to the next section down the index, as Contacts does,
    /// and past the last one to the last.
    @Test func aLetterGoesToItsSectionOrTheNextOne() {
        let shown = Self.sections("BDS#")
        #expect(AllExercisesPage.section(for: "D", among: shown) == "D")
        #expect(AllExercisesPage.section(for: "A", among: shown) == "B")
        #expect(AllExercisesPage.section(for: "E", among: shown) == "S")
        #expect(AllExercisesPage.section(for: "T", among: shown) == "#")
        #expect(AllExercisesPage.section(for: "T", among: Self.sections("BDS")) == "S")
        #expect(AllExercisesPage.section(for: "A", among: []) == nil)
    }
}
