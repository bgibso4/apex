import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The live workout's second part, against the real store in memory: the set editor, the RPE row and the card
/// closing, and a superset as one card (`LiveFixture`: the Workout demo's Pillars, started
/// on 2026-08-03, on Thursday 2026-08-20).
struct LiveWorkoutEditingTests {
    private let fixture: LiveFixture
    private var store: Store { fixture.store }

    init() throws {
        fixture = try LiveFixture()
    }

    private func started(_ storage: (any AppStorage)? = nil) throws -> (AppModel, LiveWorkoutModel) {
        try fixture.started(storage)
    }

    // MARK: The set editor (APEX README, "Workout session, set editor")

    /// A tap on a set's numbers opens the editor on them; ✓ keeps them for that set alone.
    @Test func theEditorKeepsThisSet() throws {
        let (_, live) = try started()
        live.edit("barbell-row", set: 2)
        var editor = try #require(live.editor)
        #expect(editor.title == "Set 2")
        #expect(editor.amount == 8)
        editor.weight = 165
        editor.amount = 7
        live.editor = editor

        live.saveEdit()

        #expect(live.editor == nil)
        let rows = live.workout.exercises[1].rows
        #expect(
            rows.map(\.values) == [
                SetValues(reps: 8), SetValues(pounds: 165, reps: 7), SetValues(pounds: 165, reps: 8),
                SetValues(pounds: 165, reps: 8),
            ])
        #expect(rows.allSatisfy { !$0.isLogged })
    }

    /// Remaining sets puts the open set's weight and reps in it and in every later set not logged yet, and never
    /// in a logged one (Ben, 2026-12-01: "You're not going to want to go back and change one that you already
    /// did"). Each set stays logged or not as it was.
    @Test func remainingSetsLeavesALoggedSetAlone() throws {
        let (_, live) = try started()
        try store.saveSets(exerciseID: "barbell-row", [3: SetValues(pounds: 160, reps: 8)])
        live.tick("barbell-row", set: 3)
        live.edit("barbell-row", set: 2)
        var editor = try #require(live.editor)
        editor.weight = 170
        editor.amount = 6
        editor.scope = .remainingSets
        live.editor = editor

        live.saveEdit()

        let rows = live.workout.exercises[1].rows
        #expect(
            rows.map(\.values) == [
                SetValues(reps: 8), SetValues(pounds: 170, reps: 6), SetValues(pounds: 160, reps: 8),
                SetValues(pounds: 170, reps: 6),
            ])
        #expect(rows.map(\.isLogged) == [false, false, true, false])
    }

    /// A logged set opened to be corrected takes the change itself, with Remaining sets too: it is the open set.
    @Test func remainingSetsCorrectsTheLoggedSetOpened() throws {
        let (_, live) = try started()
        try store.saveSets(exerciseID: "barbell-row", [1: SetValues(pounds: 160, reps: 8)])
        live.tick("barbell-row", set: 1)
        live.edit("barbell-row", set: 1)
        live.editor?.amount = 7
        live.editor?.scope = .remainingSets

        live.saveEdit()

        let rows = live.workout.exercises[1].rows
        #expect(rows.map(\.values.reps) == [7, 7, 7, 7])
        #expect(rows.map(\.values.pounds) == [160, 160, 160, 160])
        #expect(rows.map(\.isLogged) == [true, false, false, false])
    }

    /// The close button, a swipe down or a tap outside: nothing is kept.
    @Test func closingTheEditorKeepsNothing() throws {
        let (_, live) = try started()
        live.edit("barbell-row", set: 1)
        live.editor?.weight = 200

        live.cancelEdit()

        #expect(live.editor == nil)
        #expect(live.workout.exercises[1].rows[0].values.pounds == nil)
        #expect(try store.openWorkout()?.sets == [])
    }

    /// Ben's recording from the phone (2026-12-01): the sheet's typed field ends its editing as the sheet leaves
    /// and writes the editor once more, after ✓ had closed it. That late change opens nothing: the sheet came
    /// back on the same set again and again.
    @Test func aChangeAfterTheEditorClosedOpensNothing() throws {
        let (_, live) = try started()
        live.edit("barbell-row", set: 1)
        var late = try #require(live.editor)
        late.type(weight: "165")
        live.change(late)

        live.saveEdit()
        live.change(late)

        #expect(live.editor == nil)
    }

    /// A late change from an editor on another set leaves the one open as it is.
    @Test func aChangeFromAnotherSetsEditorLeavesTheOpenOne() throws {
        let (_, live) = try started()
        live.edit("barbell-row", set: 1)
        var late = try #require(live.editor)
        late.type(weight: "165")
        live.edit("barbell-row", set: 2)
        let open = live.editor

        live.change(late)

        #expect(live.editor == open)
    }

    /// The wheel moves on a 2.5 lb grid; a weight off it (63) is kept as it is, never rounded, and has its own
    /// place on the wheel (Ben, 2026-12-01, 10: the lead's reading).
    @Test func theWeightWheelIsOnAGridThatKeepsAWeightOffIt() throws {
        let (_, live) = try started()
        try store.saveSets(exerciseID: "barbell-row", [1: SetValues(pounds: 63, reps: 8)])
        live.edit("barbell-row", set: 1)
        let editor = try #require(live.editor)

        #expect(editor.weight == 63)
        let near = editor.weights.filter { (60...67.5).contains($0) }
        #expect(near == [60, 62.5, 63, 65, 67.5])
        #expect(editor.weights.first == 0)
    }

    /// 123: the numbers are typed, any weight; a weight not known yet opens the editor there.
    @Test func aWeightIsTypedAsAnyNumber() throws {
        let (_, live) = try started()
        live.edit("barbell-row", set: 1)
        var editor = try #require(live.editor)
        #expect(editor.mode == .typing)

        editor.type(weight: "63.25")
        editor.type(amount: "9")
        live.editor = editor
        live.saveEdit()

        #expect(live.workout.exercises[1].rows[0].values == SetValues(pounds: 63.25, reps: 9))
    }

    /// What the field shows is what ✓ would keep: a cleared field, or one that is not a number, keeps nothing.
    @Test func aFieldThatIsNotANumberIsNotKept() throws {
        let (_, live) = try started()
        try store.saveSets(exerciseID: "barbell-row", [1: SetValues(pounds: 160, reps: 8)])
        live.edit("barbell-row", set: 1)
        var editor = try #require(live.editor)
        #expect(editor.mode == .wheels)
        editor.mode = .typing

        editor.type(weight: "16o")
        editor.type(amount: "")
        live.editor = editor

        #expect(editor.weightText == "16o")
        #expect(editor.weight == nil)
        #expect(editor.amount == nil)
        #expect(!editor.canKeep)
        live.saveEdit()
        #expect(live.editor != nil)
        #expect(live.workout.exercises[1].rows[0].values == SetValues(pounds: 160, reps: 8))
    }

    /// An exercise that takes no weight has the reps wheel alone.
    @Test func aBodyweightSetEditsItsRepsAlone() throws {
        let (_, live) = try started()
        live.edit("plyo-push-up", set: 1)
        #expect(live.editor?.takesWeight == false)
    }

    @Test func aFailedEditIsSaidAndTheEditorStays() throws {
        let failing = FailingStorage(store)
        let (_, live) = try started(failing)
        live.edit("barbell-row", set: 1)
        live.editor?.weight = 165
        failing.failsWrites = true

        live.saveEdit()

        #expect(live.failureTitle == "Could not keep the set")
        #expect(live.editor?.weight == 165)
    }

    // MARK: The RPE row, and the card closing

    /// Once the last set is logged the card stays open with its RPE row; a rating is written at each step, and
    /// letting go closes the card and opens the next exercise not finished.
    @Test func aFinishedExerciseIsRatedThenCloses() throws {
        let (_, live) = try started()
        try store.saveSets(exerciseID: "barbell-row", [1: SetValues(pounds: 165, reps: 8)])
        live.open("barbell-row")
        for number in 1...4 { live.tick("barbell-row", set: number) }
        #expect(live.openExercise == "barbell-row")
        #expect(live.cards[1].card.showsRating)

        live.rate("barbell-row", rpe: 9)
        live.rate("barbell-row", rpe: 8)
        #expect(try store.openWorkout()?.ratings == ["barbell-row": 8])
        #expect(live.openExercise == "barbell-row")

        live.ratingLetGo("barbell-row")
        #expect(live.openExercise == "weighted-pull-up")
        #expect(live.cards[1].card.tally == "4/4 ✓ · RPE 8")
    }

    /// The system slider's thumb sits at 6 before any rating: touched and let go there, it rates 6, with no step's
    /// tap (the lab's slider: the first touch on 6 is no step). A rating already given is kept.
    @Test func anUntouchedThumbLetGoRatesSixSilently() throws {
        let (_, live) = try started()
        try store.saveSets(exerciseID: "barbell-row", [1: SetValues(pounds: 165, reps: 8)])
        live.open("barbell-row")
        for number in 1...4 { live.tick("barbell-row", set: number) }
        let felt = live.felt

        live.rateUntouched("barbell-row")
        #expect(try store.openWorkout()?.ratings == ["barbell-row": 6])
        #expect(live.felt == felt)

        live.rate("barbell-row", rpe: 8)
        live.rateUntouched("barbell-row")
        #expect(try store.openWorkout()?.ratings == ["barbell-row": 8])
    }

    // MARK: A superset as one card (the live demo)

    /// Its heading says the round it is on, then that every round is done.
    @Test func aSupersetsHeadingCountsItsRounds() throws {
        let (_, live) = try started()
        let place = try #require(live.cards.first { $0.card.id == "plyo-push-up" }?.superset)
        #expect(live.roundNote(ofSuperset: place).text == "Round 1 of 3")
        #expect(!live.roundNote(ofSuperset: place).isDone)

        live.tick("plyo-push-up", set: 1)
        #expect(live.roundNote(ofSuperset: place).text == "Round 1 of 3")
        // ▶ then ■: the plank is a timed set.
        live.tick("copenhagen-plank", set: 1)
        live.tick("copenhagen-plank", set: 1)
        #expect(live.roundNote(ofSuperset: place).text == "Round 2 of 3")

        for number in 2...3 {
            live.tick("plyo-push-up", set: number)
            // ▶ then ■: the plank is a timed set.
            live.tick("copenhagen-plank", set: number)
            live.tick("copenhagen-plank", set: number)
        }
        #expect(live.roundNote(ofSuperset: place).text == "✓ 3 rounds")
        #expect(live.roundNote(ofSuperset: place).isDone)
    }

    /// Weights and reps open the editor, and so does a timed card's time (the time editor).
    @Test func setsOfRepsAreEditable() throws {
        let (_, live) = try started()
        #expect(live.cards.first { $0.card.id == "barbell-row" }?.card.editsSets == true)
        #expect(live.cards.first { $0.card.id == "copenhagen-plank" }?.card.editsSets == true)
    }

    /// A rated exercise whose last set is taken back and logged again hands on, as its rating did.
    @Test func aRatedExerciseFinishedAgainHandsOn() throws {
        let (_, live) = try started()
        try store.saveSets(exerciseID: "barbell-row", [1: SetValues(pounds: 165, reps: 8)])
        live.open("barbell-row")
        for number in 1...4 { live.tick("barbell-row", set: number) }
        live.rate("barbell-row", rpe: 8)
        live.open("barbell-row")

        live.tick("barbell-row", set: 4)
        live.tick("barbell-row", set: 4)

        #expect(live.openExercise == "weighted-pull-up")
    }

    /// Let go with no rating, the card stays; a superset's member hands on to the next with a round left.
    @Test func lettingGoWithNoRatingKeepsTheCardOpen() throws {
        let (_, live) = try started()
        for round in 1...3 {
            live.tick("plyo-push-up", set: round)
            if round < 3 { live.tick("copenhagen-plank", set: round) }
        }
        live.ratingLetGo("plyo-push-up")
        #expect(live.openExercise == "plyo-push-up")

        live.rate("plyo-push-up", rpe: 7)
        live.ratingLetGo("plyo-push-up")
        #expect(live.openExercise == "copenhagen-plank")
        #expect(live.cards.first { $0.card.id == "plyo-push-up" }?.card.memberTally == "✓ · RPE 7")
        #expect(live.cards.first { $0.card.id == "copenhagen-plank" }?.card.memberTally.isEmpty == true)
    }

    /// A test week's heavy single plans one rep: its typed weight is kept with it, and then logs it.
    @Test func aHeavySinglesTypedWeightKeepsAndLogs() throws {
        let squat = Exercise(id: "squat", name: "Squat", takesWeight: true)
        let program = Program(
            id: "test",
            name: "Test",
            goal: "",
            level: "",
            line: "",
            blocks: [Program.Block("Test", weeks: 1)],
            weekStart: .monday,
            sessions: [Program.Session("Day", on: .monday, slots: [.single(.mainLift(squat))])],
            mainLifts: [MainLift(squat, weeks: [.test])]
        )
        let monday = try #require(Day(iso: "2026-08-17"))
        try store.startRun(of: "test", on: monday)
        let programs = ProgramsModel(
            programs: [program], storage: store, today: { monday }, now: { .now }, zone: { .gmt })
        let app = AppModel(home: HomeModel(programs: programs))
        app.workout.start()
        let live = try #require(app.workout.live)

        live.edit("squat", set: 1)
        live.editor?.type(weight: "315")
        #expect(live.editor?.canKeep == true)
        live.saveEdit()
        live.tick("squat", set: 1)

        #expect(live.editor == nil)
        #expect(live.workout.exercises[0].rows[0].isLogged)
    }
}
