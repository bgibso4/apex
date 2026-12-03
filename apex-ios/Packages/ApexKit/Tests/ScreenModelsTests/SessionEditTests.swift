import Core
import Foundation
import ScreenModels
import Store
import Testing
import Training

/// Edit session (9b): the draft, its one write and the form's values, on the real store in memory with Session
/// detail's fixture (`LiveFixture.finishedSession()`).
struct SessionEditTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    private func done() throws -> UUID { try fixture.finishedSession() }

    private func model(_ id: UUID) -> SessionDetailModel { fixture.sessionDetail(id) }

    private func page(_ model: SessionDetailModel) throws -> SessionDetailPage { try LiveFixture.page(of: model) }

    private func editing(_ id: UUID) throws -> SessionDetailModel {
        let model = model(id)
        model.startEditing()
        _ = try #require(model.draft)
        return model
    }

    /// Each set field's name in the keyboard's bar.
    @Test func eachSetFieldHasItsNameForTheKeyboardBar() {
        #expect(
            [SetField.weight(.standard), .reps, .seconds, .meters].map(\.name) == [
                "Weight", "Reps", "Time", "Distance",
            ])
    }

    @Test func editingStartsUnchangedAndASaveWithNoChangeWritesNothing() throws {
        let id = try done()
        let model = try editing(id)
        let before = try fixture.store.finishedWorkout(id)

        #expect(model.draft?.isChanged == false)
        #expect(model.draft?.ends == "Ends 3:23 pm")
        #expect(model.draft?.duration == "1 h 23 m")
        #expect(model.draft?.sets(of: "barbell-row").map(\.reps) == [8, 8, 8, 7])
        model.save()

        #expect(try fixture.store.finishedWorkout(id) == before)
    }

    /// Review focus: an edit that lowers a set below its PR takes the PR away once saved.
    @Test func loweringTheRecordSetTakesThePRAway() throws {
        let model = try editing(try done())
        for number in 1...4 {
            model.draft?.change("weighted-pull-up", set: number, to: SetValues(pounds: 40, reps: 5))
        }
        #expect(model.draft?.isChanged == true)

        model.save()

        let page = try page(model)
        #expect(model.draft == nil)
        #expect(page.exercises[0].rows.map(\.isRecord) == [false, false, false, false])
        #expect(page.heading.stats[1] == SummaryStat([.number("1")], label: "PRs"))
    }

    /// The tag is on the set that earned the PR, wherever it is: a heavier third set takes it from the first.
    @Test func thePRTagIsOnTheSetThatEarnedIt() throws {
        let model = try editing(try done())
        model.draft?.change("weighted-pull-up", set: 3, to: SetValues(pounds: 50, reps: 5))

        model.save()

        #expect(try page(model).exercises[0].rows.map(\.isRecord) == [false, false, true, false])
    }

    /// Review focus: a start moved before the workout it beat judges its PRs in the new order: nothing before it,
    /// so none.
    @Test func movingTheStartBeforeAnotherWorkoutJudgesPRsInTheNewOrder() throws {
        let model = try editing(try done())
        model.draft?.startedAt.addTimeInterval(-8 * 86_400)

        model.save()

        let page = try page(model)
        #expect(page.title == "Wed, Aug 12")
        #expect(page.heading.stats[1] == SummaryStat([.number("0")], label: "PRs"))
    }

    /// Review focus: Duration is minutes from the start, at least 1, so the end is never before the start.
    @Test func durationIsAtLeastAMinute() throws {
        let model = try editing(try done())
        model.draft?.durationMinutes = -5

        #expect(model.draft?.durationMinutes == 1)
        let edit = try #require(model.draft?.edit)
        #expect(edit.finishedAt.timeIntervalSince(edit.startedAt) == 60)
    }

    /// An RPE outside 6 to 10, which the table refuses, changes nothing; nil clears it.
    @Test func aRatingOutsideSixToTenChangesNothing() throws {
        let model = try editing(try done())
        model.draft?.rate("barbell-row", 5)
        model.draft?.rate("barbell-row", 11)
        #expect(model.draft?.ratings["barbell-row"] == 8)
        model.draft?.rate("barbell-row", nil)
        #expect(model.draft?.ratings["barbell-row"] == nil)
    }

    /// Add set copies the last; it is logged at the workout's end and drawn as a row past the plan.
    @Test func aSetAddedCopiesTheLastAndIsARowOnceSaved() throws {
        let model = try editing(try done())
        model.draft?.addSet(to: "barbell-row")
        #expect(model.draft?.sets(of: "barbell-row").count == 5)
        #expect(model.draft?.sets(of: "barbell-row").last == SetValues(pounds: 165, reps: 7))

        model.save()

        #expect(try page(model).exercises[1].rows.map(\.number) == [1, 2, 3, 4, 5])
    }

    /// Removing a set moves the later ones up; removing every set of an exercise removes its card; undoing every
    /// change leaves nothing changed.
    @Test func removingSetsAndExercisesAndUndoing() throws {
        let model = try editing(try done())
        model.draft?.removeSet(of: "barbell-row", number: 2)
        #expect(model.draft?.sets(of: "barbell-row").map(\.reps) == [8, 8, 7])
        model.draft?.removeSet(of: "copenhagen-plank", number: 1)
        model.draft?.removeExercise("weighted-pull-up")

        model.save()

        #expect(try page(model).exercises.map(\.name) == ["Barbell Row"])

        model.startEditing()
        model.draft?.addSet(to: "barbell-row")
        model.draft?.rate("barbell-row", 9)
        model.draft?.toggle(ProtocolTick(.warmUp, "Jump Rope"))
        #expect(model.draft?.isChanged == true)
        model.draft?.removeSet(of: "barbell-row", number: 4)
        model.draft?.rate("barbell-row", 8)
        model.draft?.toggle(ProtocolTick(.warmUp, "Jump Rope"))
        #expect(model.draft?.isChanged == false)
    }

    @Test func closeAsksOnlyWithChangesAndDiscardWritesNothing() throws {
        let id = try done()
        let model = try editing(id)
        model.close()
        #expect(model.draft == nil)
        #expect(!model.isAskingToDiscard)

        model.startEditing()
        model.draft?.rate("barbell-row", 10)
        model.close()
        #expect(model.isAskingToDiscard)
        model.discard()

        #expect(model.draft == nil)
        #expect(try fixture.store.finishedWorkout(id)?.record.ratings["barbell-row"] == 8)
    }

    @Test func aFailedSaveIsSaidAndTheFormStays() throws {
        let id = try done()
        let model = SessionDetailModel(
            id: id, storage: FailingStorage(fixture.store, failsWrites: true), programs: Program.samples)
        model.startEditing()
        model.draft?.rate("barbell-row", 10)

        model.save()

        #expect(model.failure != nil)
        #expect(model.draft?.isChanged == true)
    }

    // MARK: The edit form (9b, Task 5)

    /// When's pills read the draft in the workout's zone; a day picked keeps the start's time, a time picked keeps
    /// its day; Duration's two wheels are its hours and the minutes over them.
    @Test func theWhenPillsAndTheirPickers() throws {
        let model = try editing(try done())
        #expect(model.draft?.dateLabel == "Thu, Aug 20")
        #expect(model.draft?.startLabel == "2:00 pm")
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt

        model.draft?.day = try #require(calendar.date(from: DateComponents(year: 2026, month: 8, day: 18, hour: 9)))
        #expect(model.draft?.dateLabel == "Tue, Aug 18")
        #expect(model.draft?.startLabel == "2:00 pm")
        model.draft?.timeOfDay = try #require(
            calendar.date(from: DateComponents(year: 2026, month: 1, day: 1, hour: 7, minute: 5)))
        #expect(model.draft?.dateLabel == "Tue, Aug 18")
        #expect(model.draft?.startLabel == "7:05 am")

        #expect(model.draft?.durationHours == 1)
        #expect(model.draft?.durationRestMinutes == 23)
        model.draft?.durationHours = 0
        #expect(model.draft?.durationMinutes == 23)
        model.draft?.durationRestMinutes = 40
        #expect(model.draft?.duration == "40 min")
    }

    /// A field's words and back: pounds as entered, never rounded; an empty field clears the number; what is not a
    /// number changes nothing.
    @Test func aSetFieldReadsAndWritesItsNumber() {
        var values = SetValues(pounds: 162.5, reps: 8)
        #expect(SetField.weight(.standard).text(of: values) == "162.5")
        #expect(SetField.reps.text(of: values) == "8")
        #expect(SetField.seconds.text(of: values).isEmpty)

        SetField.weight(.standard).write("170", to: &values)
        SetField.reps.write("x", to: &values)
        #expect(values == SetValues(pounds: 170, reps: 8))
        SetField.weight(.standard).write("10000", to: &values)
        #expect(values.pounds == 170)
        SetField.reps.write("", to: &values)
        SetField.seconds.write("45", to: &values)
        #expect(values == SetValues(pounds: 170, seconds: 45))
    }

    /// Each card says which of a set's numbers its columns edit: weight and reps, or a time alone.
    @Test func aCardNamesTheFieldsOfItsColumns() throws {
        let page = try page(model(try done()))
        #expect(page.exercises[0].loadField == .weight(.standard))
        #expect(page.exercises[0].valueField == .reps)
        #expect(page.exercises[2].loadField == nil)
        #expect(page.exercises[2].valueField == .seconds)
        #expect(page.protocols.map(\.part) == [.warmUp, .postWorkout])
    }

    /// The remove-exercise trash asks first; confirmed, the exercise's sets and rating leave the draft.
    @Test func removingAnExerciseAsksFirst() throws {
        let model = try editing(try done())
        let card = try page(model).exercises[1]
        model.askToRemove(card)
        #expect(model.removing?.removeMessage == "Remove Barbell Row from this session? Its sets and note go with it.")
        #expect(model.draft?.isChanged == false)

        model.confirmRemove()

        #expect(model.removing == nil)
        #expect(model.draft?.sets(of: "barbell-row").isEmpty == true)
        #expect(model.draft?.isChanged == true)
    }

    // MARK: Notes (9c)

    /// A note is on the page only when one is written: the workout's under Notes, an exercise's at its card's foot.
    @Test func notesAreOnThePageOnlyWhenWritten() throws {
        let id = try done()
        #expect(try page(model(id)).note == nil)
        #expect(try page(model(id)).exercises.map(\.note) == [nil, nil, nil])

        try fixture.writeNotes(id, [nil: LiveFixture.workoutNote, "weighted-pull-up": LiveFixture.pullUpNote])

        let page = try page(model(id))
        #expect(page.note == LiveFixture.workoutNote)
        #expect(page.exercises.map(\.note) == [LiveFixture.pullUpNote, nil, nil])
    }

    /// A note is stored as typed, but read on the page it ends at its last character: blank lines after it show
    /// nothing.
    @Test func aNoteOnThePageEndsAtItsLastCharacter() throws {
        let id = try done()
        try fixture.writeNotes(id, [nil: "Busy gym.\n\n", "weighted-pull-up": "Belt on.\n "])

        let page = try page(model(id))
        #expect(page.note == "Busy gym.")
        #expect(page.exercises.map(\.note) == ["Belt on.", nil, nil])
        #expect(try fixture.store.finishedWorkout(id)?.record.notes[nil] == "Busy gym.\n\n")
    }

    /// A note typed is a change until it is typed back, and ✓ saves it once, read back on the page.
    @Test func anEditedNoteIsAChangeAndIsSaved() throws {
        let id = try done()
        let model = try editing(id)

        model.draft?.notes["barbell-row"] = "Straps on the last two."
        #expect(model.draft?.isChanged == true)
        model.draft?.notes["barbell-row"] = ""
        #expect(model.draft?.isChanged == false)

        model.draft?.notes[nil] = "Busy gym."
        model.draft?.notes["barbell-row"] = "Straps on the last two."
        model.save()

        let page = try page(model)
        #expect(page.note == "Busy gym.")
        #expect(page.exercises.map(\.note) == [nil, "Straps on the last two.", nil])
        #expect(try fixture.store.finishedWorkout(id)?.record.notes[nil] == "Busy gym.")
    }

    /// The remove-exercise dialog says "Its sets and note go with it": removing it, or swiping its last set away,
    /// takes its note.
    @Test func removingAnExerciseTakesItsNote() throws {
        let id = try done()
        try fixture.writeNotes(id, ["weighted-pull-up": LiveFixture.pullUpNote, "copenhagen-plank": "Easy."])
        let model = try editing(id)

        model.draft?.removeExercise("weighted-pull-up")
        model.draft?.removeSet(of: "copenhagen-plank", number: 1)

        #expect(model.draft?.notes.texts.isEmpty == true)
    }

    /// A field writes once more as it leaves (the Note sheet, Ben, 2026-12-03): the draft, written after ✓ closed
    /// Edit session, opens nothing.
    @Test func aChangeAfterEditingClosedOpensNothing() throws {
        let id = try done()
        let model = try editing(id)
        var late = try #require(model.draft)
        late.startedAt.addTimeInterval(60)
        model.changeDraft(late)
        #expect(model.draft == late)

        model.save()
        model.changeDraft(late)

        #expect(model.draft == nil)
    }
}
