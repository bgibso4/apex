import Testing
import Training

struct WorkoutNotesTests {
    @Test func aNoteOfOnlySpacesIsNoNote() {
        var notes = WorkoutNotes([nil: "Busy.", "back-squat": " \n"])
        #expect(notes.texts == [nil: "Busy."])
        notes[nil] = ""
        #expect(notes == WorkoutNotes())
        #expect(notes["back-squat"].isEmpty)
    }

    /// A note is kept as typed; read, it ends at its last character, so blank lines after it draw nothing.
    @Test func aNoteReadEndsAtItsLastCharacter() {
        let notes = WorkoutNotes([nil: "  Busy.\n\nBelt on.\n\n ", "back-squat": "Belt."])

        #expect(notes.read(nil) == "  Busy.\n\nBelt on.")
        #expect(notes.read("back-squat") == "Belt.")
        #expect(notes.read("barbell-row") == nil)
        #expect(notes[nil] == "  Busy.\n\nBelt on.\n\n ")
    }
}
