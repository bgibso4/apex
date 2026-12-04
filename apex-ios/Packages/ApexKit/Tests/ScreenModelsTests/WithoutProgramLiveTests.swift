import Core
import Foundation
import ScreenModels
import Store
import Testing
import Training

/// A workout without a program, started and logged (plan 2026-12-04-workout-without-a-program, PR B; Ben's picks,
/// docs/decisions/2026-12-04-workout-without-a-program/): the line under No Active Program and under the paused
/// card starts one, on Home and on the Workout tab; Home resumes it with or without a run; the live workout has
/// no parts, an empty state, one "Add" while empty, Add set on every card, and a never-done exercise comes with
/// one set. The Workout demo's Pillars on Thursday 2026-08-20, on the real store in memory.
@MainActor struct WithoutProgramLiveTests {
    private struct Unexpected: Error {}

    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    // MARK: - The way in

    @Test func homesLineWithNoProgramStartsOneOnTheWorkoutTab() throws {
        let app = fixture.appWithNoProgram()

        app.home.logWithoutProgram()

        let live = try #require(app.workout.live)
        #expect(app.selectedTab == .workout)
        #expect(live.program == nil)
        #expect(live.session.name == "Workout")
        #expect(live.isEmpty)
    }

    @Test func theWorkoutTabsLineStartsOne() throws {
        let app = fixture.appWithNoProgram()

        app.workout.logWithoutProgram()

        #expect(try #require(app.workout.live).program == nil)
    }

    /// Under the paused card it starts one, and the run stays paused: it stands alone (Ben, pick 6).
    @Test func thePausedCardsLineStartsOneAndTheRunStaysPaused() throws {
        let app = try fixture.app()
        try fixture.store.pauseRun(on: try #require(Day(iso: "2026-08-20")))
        guard case .loaded(.active(let home)) = app.home.program, case .paused = home.today else {
            throw Unexpected()
        }

        app.home.secondary(of: home.today)

        #expect(try #require(app.workout.live).program == nil)
        #expect(try fixture.store.currentRun()?.openPause != nil)
    }

    // MARK: - Home while it is open

    /// With no program running, Home resumes it in No Active Program's place.
    @Test func homeResumesItWithNoProgram() throws {
        let app = fixture.appWithNoProgram()
        try fixture.store.startWorkoutWithoutProgram(at: fixture.clock.now, in: .gmt)

        let card = try #require(app.home.resumeWithoutProgram)

        #expect(card.title == "Workout")
        #expect(card.progress == "No exercises yet")
        #expect(app.home.topCard == .resumeWithoutProgram)
    }

    /// Never "All 0 exercises logged": an empty workout says it has none yet.
    @Test func anEmptyWorkoutsResumeCardSaysNoExercisesYet() throws {
        let app = try fixture.app()
        try fixture.store.startWorkoutWithoutProgram(at: fixture.clock.now, in: .gmt)
        guard case .loaded(.active(let home)) = app.home.program, case .resume(let card) = home.today else {
            throw Unexpected()
        }

        #expect(card.progress == "No exercises yet")
    }

    // MARK: - The live workout

    /// No Warm-up · Exercises · Post-workout: nothing is planned for either protocol.
    @Test func itHasNoPartsAndStartsEmpty() throws {
        let live = try begun()

        #expect(live.parts.isEmpty)
        #expect(live.isEmpty)
    }

    /// With nothing in the workout, Do it next and Add to end mean one thing: one Add. The pair comes back once an
    /// exercise is in.
    @Test func whileEmptyThePickerPlacesWithOneAdd() throws {
        let live = try begun()

        live.openAdd()
        #expect(try #require(live.picker).asksWhere == false)
        live.pickRow("back-squat")
        live.addPicked(next: false)
        live.openAdd()

        #expect(try #require(live.picker).asksWhere)
    }

    /// An exercise never done comes with one set, to fill in (the mock's "1 set, no history yet").
    @Test func aNeverDoneExerciseComesWithOneSet() throws {
        let live = try begun()

        add("back-squat", to: live)

        #expect(rows(of: "back-squat", in: live).count == 1)
    }

    /// Add set is on every card, with no Edit sets first (Ben, pick 6: "Always shown here"), and writes the set.
    @Test func addSetAddsASetWithNoEditSets() throws {
        let live = try begun()
        add("back-squat", to: live)

        #expect(live.addsSetsAnytime)
        live.addSet("back-squat")

        #expect(!live.isEditingSets)
        #expect(rows(of: "back-squat", in: live).count == 2)
    }

    /// A program's workout keeps Edit sets: Add set outside it does nothing.
    @Test func aProgramsWorkoutAddsSetsOnlyInEditSets() throws {
        let (_, live) = try fixture.started()
        let before = rows(of: "barbell-row", in: live).count

        #expect(!live.addsSetsAnytime)
        live.addSet("barbell-row")

        #expect(rows(of: "barbell-row", in: live).count == before)
    }

    /// Mock 2a's line: "0 exercises", never "0 of 0 exercises".
    @Test func anEmptyWorkoutCountsNoExercises() throws {
        #expect(try begun().count == "0 exercises")
    }

    /// An empty workout cannot be finished: it would keep a workout with nothing in it. Discard leaves it.
    @Test func anEmptyWorkoutCannotBeFinished() throws {
        let app = fixture.appWithNoProgram()
        app.home.logWithoutProgram()
        let live = try #require(app.workout.live)

        #expect(!live.canEnd)
        live.askToFinish()

        #expect(app.workout.complete == nil)
        #expect(app.workout.live != nil)
        #expect(!live.isSkipping)
    }

    /// The never-done set is the live demo's empty-weight card ("Never done falls back to the empty-weight card"):
    /// its weight and reps are empty to fill in, never 0, and the card says it was never done. Mock 4a draws a dim
    /// "–" there: NEEDS BEN, default the app's one empty cell.
    @Test func theNeverDoneSetIsEmptyToFillIn() throws {
        let live = try begun()
        add("back-squat", to: live)

        let card = try #require(live.cards.first { $0.card.id == "back-squat" }?.card)
        let row = try #require(card.rows.first)

        #expect(row.load.isEmpty)
        #expect(row.value.isEmpty)
        #expect(card.lastLine == "Never done")
    }

    /// Opened four hours on with nothing in it, Finish as it is keeps nothing: the empty workout is discarded.
    @Test func anEmptyWorkoutFinishedAsItIsIsDiscarded() throws {
        let app = fixture.appWithNoProgram()
        app.home.logWithoutProgram()
        let live = try #require(app.workout.live)

        live.finishAsItIs()

        #expect(app.workout.complete == nil)
        #expect(app.workout.live == nil)
        #expect(try fixture.store.openWorkout() == nil)
        #expect(try fixture.store.finishedWorkouts().isEmpty)
    }

    /// A program's session that plans nothing is never the empty workout: it finishes as planned (the run's last
    /// session in the sample Pillars' last week, `ProgramReviewWiringTests`).
    @Test func aProgramsWorkoutIsNeverTheEmptyOne() throws {
        let (_, live) = try fixture.started()

        #expect(!live.isEmpty)
        #expect(live.canEnd)
    }

    /// Once an exercise is in, it can be finished as any workout: Workout complete follows.
    @Test func itFinishesOnceAnExerciseIsIn() throws {
        let app = fixture.appWithNoProgram()
        app.home.logWithoutProgram()
        let live = try #require(app.workout.live)
        add("back-squat", to: live)

        #expect(live.canEnd)
        live.askToFinish()
        live.confirmFinish()

        #expect(app.workout.complete != nil)
    }

    /// A program's workout keeps three sets for a never-done exercise it adds (issue 316, point 3, default no).
    @Test func aProgramsNeverDoneAddKeepsThreeSets() throws {
        let (_, live) = try fixture.started()

        add("hip-flexor-curl", to: live)

        #expect(rows(of: "hip-flexor-curl", in: live).count == 3)
    }

    // MARK: -

    /// No program running, then a workout without one started from Home's line.
    private func begun() throws -> LiveWorkoutModel {
        let app = fixture.appWithNoProgram()
        app.home.logWithoutProgram()
        return try #require(app.workout.live)
    }

    private func add(_ id: Exercise.ID, to live: LiveWorkoutModel) {
        live.openAdd()
        live.pickRow(id)
        live.addPicked(next: false)
    }

    private func rows(of id: Exercise.ID, in live: LiveWorkoutModel) -> [LiveWorkout.Row] {
        live.workout.exercises.first { $0.exercise.id == id }?.rows ?? []
    }
}
