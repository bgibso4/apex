import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// A card's Note (the live demo's `openNote`, `saveNote` and the Note sheet): the sheet opens on the note there,
/// its chips add their words, ✓ keeps the draft trimmed and ✕ keeps nothing. Against the real store in memory
/// (`LiveFixture`: the Workout demo's Pillars, on Thursday 2026-08-20).
struct LiveWorkoutNoteTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    @Test func theSheetOpensEmptyWithTheExercisesNameAsItsPlaceholder() throws {
        let (_, live) = try fixture.started()

        live.openNote("barbell-row")

        #expect(live.noteSheet?.placeholder == "Note for Barbell Row")
        #expect(live.noteSheet?.draft.isEmpty == true)
        #expect(NoteSheet.chips == ["felt heavy", "machine busy", "form cue"])
    }

    /// A chip adds its words, after ", " when the draft has text.
    @Test func aChipAddsItsWords() throws {
        let (_, live) = try fixture.started()
        live.openNote("barbell-row")

        live.noteSheet?.add("felt heavy")
        #expect(live.noteSheet?.draft == "felt heavy")
        live.noteSheet?.add("machine busy")
        #expect(live.noteSheet?.draft == "felt heavy, machine busy")
    }

    /// ✓ keeps the draft trimmed; the card then shows it, and the sheet opens on it again.
    @Test func saveKeepsTheDraftTrimmedAndTheCardShowsIt() throws {
        let (_, live) = try fixture.started()
        live.openNote("barbell-row")
        live.noteSheet?.draft = "  felt heavy \n"

        live.saveNote()

        #expect(live.noteSheet == nil)
        #expect(try fixture.store.openWorkout()?.notes["barbell-row"] == "felt heavy")
        #expect(live.cards.first { $0.card.id == "barbell-row" }?.card.note == "felt heavy")
        live.openNote("barbell-row")
        #expect(live.noteSheet?.draft == "felt heavy")
    }

    /// A note emptied and kept is taken away: the card shows none.
    @Test func anEmptiedNoteIsTakenAway() throws {
        let (_, live) = try fixture.started()
        try fixture.store.note(exerciseID: "barbell-row", "felt heavy")
        live.openNote("barbell-row")
        live.noteSheet?.draft = " "

        live.saveNote()

        #expect(live.cards.first { $0.card.id == "barbell-row" }?.card.note == nil)
    }

    @Test func cancelKeepsNothing() throws {
        let (_, live) = try fixture.started()
        live.openNote("barbell-row")
        live.noteSheet?.draft = "felt heavy"

        live.cancelNote()

        #expect(live.noteSheet == nil)
        #expect(try fixture.store.openWorkout()?.notes == WorkoutNotes())
    }

    @Test func aFailedSaveIsSaidAndTheSheetStays() throws {
        let failing = FailingStorage(fixture.store)
        let (_, live) = try fixture.started(failing)
        live.openNote("barbell-row")
        live.noteSheet?.draft = "felt heavy"
        failing.failsWrites = true

        live.saveNote()

        #expect(live.failureTitle == "Could not keep the note")
        #expect(live.noteSheet?.draft == "felt heavy")
    }
}
