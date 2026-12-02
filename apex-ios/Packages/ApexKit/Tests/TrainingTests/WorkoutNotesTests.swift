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
}
