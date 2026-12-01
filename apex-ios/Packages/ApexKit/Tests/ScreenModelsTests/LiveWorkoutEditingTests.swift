import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The live workout's second part, against the real store in memory: the set editor, the RPE row and the card
/// closing, the last time an exercise was done (5A), and Ben's haptic picks. The Workout demo's Pillars, started
/// on 2026-08-03, on Thursday 2026-08-20 (Upper Strength · Heavy Pull).
struct LiveWorkoutEditingTests {
    private let store: Store
    private let bell = StorageBell()
    private let today = Today("2026-08-20")
    private let clock = Moment(1_787_234_400)  // 2026-08-20T14:00:00Z
    /// The app of the test, kept: it listens to the bell, so a write made straight to the store reaches the
    /// workout only while it lives.
    private let kept = Kept()

    private final class Kept {
        var app: AppModel?
    }

    init() throws {
        store = try Store(.inMemory, bell: bell)
    }

    private func started(_ storage: (any AppStorage)? = nil) throws -> (AppModel, LiveWorkoutModel) {
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
        let today = today
        let clock = clock
        let programs = ProgramsModel(
            programs: Program.samples,
            storage: storage ?? store,
            today: { today.day },
            now: { clock.now },
            zone: { .gmt }
        )
        let app = AppModel(home: HomeModel(programs: programs), bell: bell)
        app.workout.start()
        kept.app = app
        return (app, try #require(app.workout.live))
    }

    // MARK: The set editor (APEX README, "Workout session, set editor")

    /// A tap on a set's numbers opens the editor on them; ✓ keeps them for that set alone.
    @Test func theEditorKeepsThisSet() throws {
        let (_, live) = try started()
        live.edit("barbell-row", set: 2)
        var editor = try #require(live.editor)
        #expect(editor.title == "Set 2")
        #expect(editor.reps == 8)
        editor.weight = 165
        editor.reps = 7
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

    /// All sets puts the open set's weight and reps in every set of the exercise, logged ones included, and
    /// leaves whether each is logged as it was.
    @Test func theEditorKeepsAllSets() throws {
        let (_, live) = try started()
        try store.saveSets(exerciseID: "barbell-row", [1: SetValues(pounds: 160, reps: 8)])
        live.tick("barbell-row", set: 1)
        live.edit("barbell-row", set: 2)
        var editor = try #require(live.editor)
        editor.weight = 170
        editor.reps = 6
        editor.scope = .allSets
        live.editor = editor

        live.saveEdit()

        let rows = live.workout.exercises[1].rows
        #expect(rows.allSatisfy { $0.values == SetValues(pounds: 170, reps: 6) })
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
        editor.type(reps: "9")
        live.editor = editor
        live.saveEdit()

        #expect(live.workout.exercises[1].rows[0].values == SetValues(pounds: 63.25, reps: 9))
    }

    @Test func typingWhatIsNotANumberLeavesTheNumberAsItWas() throws {
        let (_, live) = try started()
        try store.saveSets(exerciseID: "barbell-row", [1: SetValues(pounds: 160, reps: 8)])
        live.edit("barbell-row", set: 1)
        var editor = try #require(live.editor)
        #expect(editor.mode == .wheels)
        editor.mode = .typing

        editor.type(weight: "16o")
        editor.type(reps: "")

        #expect(editor.weight == 160)
        #expect(editor.reps == 8)
        #expect(editor.weightText == "16o")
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

    // MARK: The last time (5A)

    /// An accessory done before starts from the weights it was done at, and its card says what was done.
    @Test func anAccessoryStartsFromTheLastTime() throws {
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
        let before = clock.now.addingTimeInterval(-7 * 86_400)
        try store.startWorkout(week: 2, sessionID: "upper-strength-heavy-pull", at: before, in: .gmt)
        for number in 1...4 {
            try store.logSet(
                exerciseID: "barbell-row",
                number: number,
                values: SetValues(pounds: 160, reps: 8),
                at: before.addingTimeInterval(Double(number) * 60),
                in: .gmt
            )
        }
        try store.rate(exerciseID: "barbell-row", rpe: 8)
        try store.finishWorkout(at: before.addingTimeInterval(3600))

        let (_, live) = try started()

        #expect(live.workout.exercises[1].rows.map(\.values.pounds) == [160, 160, 160, 160])
        #expect(live.cards[1].card.lastLine == "Last 160 lb × 8 · 8 · 8 · 8 · RPE 8")
        #expect(live.cards[2].card.lastLine == nil)
    }

    /// Weights that would have been there are never passed off as none.
    @Test func aFailedReadOfTheLastTimeIsSaid() throws {
        let failing = FailingStorage(store)
        failing.failsLastTimesRead = true

        let (_, live) = try started(failing)

        #expect(live.failure != nil)
        #expect(live.failureTitle == "Could not read your last sets")
    }

    // MARK: Haptics (Ben's picks in the device lab, 2026-12-01)

    @Test func eachMomentPlaysBensPick() {
        #expect(WorkoutMoment.finished.tap == .success)
        #expect(WorkoutMoment.personalRecord.tap == .success)
        #expect(WorkoutMoment.protocolTicked.tap == .selection)
        #expect(WorkoutMoment.setLogged.tap == .selection)
        #expect(WorkoutMoment.setUnlogged.tap == nil)
        #expect(WorkoutMoment.restAtZero.tap == .firm)
        #expect(WorkoutMoment.rpeStep.tap == .selection)
        #expect(WorkoutMoment.timedSet.tap == .selection)
        #expect(WorkoutMoment.reorder.tap == .light)
    }

    /// A write that went through plays its moment's tap; one with no tap plays nothing.
    @Test func aLoggedSetPlaysAndAnUnloggedOneDoesNot() throws {
        let (_, live) = try started()
        live.tick("plyo-push-up", set: 1)
        let logged = try #require(live.felt)
        #expect(logged.tap == .selection)

        live.tick("plyo-push-up", set: 1)
        #expect(live.felt == logged)

        live.tick("plyo-push-up", set: 1)
        #expect(live.felt != logged)
        #expect(live.felt?.tap == .selection)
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
        live.tick("copenhagen-plank", set: 1)
        #expect(live.roundNote(ofSuperset: place).text == "Round 2 of 3")

        for number in 2...3 {
            live.tick("plyo-push-up", set: number)
            live.tick("copenhagen-plank", set: number)
        }
        #expect(live.roundNote(ofSuperset: place).text == "✓ 3 rounds")
        #expect(live.roundNote(ofSuperset: place).isDone)
    }

    /// Weights and reps open the editor; a time, a distance or a round's tick do not (their editors come later).
    @Test func setsOfRepsAreEditable() throws {
        let (_, live) = try started()
        #expect(live.cards.first { $0.card.id == "barbell-row" }?.card.editsSets == true)
        #expect(live.cards.first { $0.card.id == "copenhagen-plank" }?.card.editsSets == false)
    }
}
