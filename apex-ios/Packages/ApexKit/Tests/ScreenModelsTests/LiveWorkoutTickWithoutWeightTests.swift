import ScreenModels
import Testing
import Training

/// Ben's report from the phone (2026-12-01): "the exercises on a second workout of the day are not logging". His
/// phone's database had the second workout's protocol ticks and no set: every exercise of Upper Strength · Heavy
/// Pull takes a weight, he has no est. 1RM and no last time, so every row's weight was empty, and a tick on a set
/// that cannot be logged did nothing and said nothing. The first workout that day had only bodyweight and timed
/// work. Reproduced on his own Pillars' Sunday, whose first exercise is a main lift with no est. 1RM.
struct LiveWorkoutTickWithoutWeightTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture.bensSunday()
    }

    /// A tick on a set with no weight opens the set editor on that set, ready to type it.
    @Test func aTickWithNoWeightOpensTheEditor() throws {
        let (_, live) = try fixture.started()

        live.tick("back-squat", set: 1)

        let editor = try #require(live.editor)
        #expect(editor.exerciseID == "back-squat")
        #expect(editor.number == 1)
        #expect(editor.mode == .typing)
    }

    /// ✓ on the editor a tick opened keeps the weight and logs the set, as the tick meant.
    @Test func keepingTheWeightLogsTheSet() throws {
        let (_, live) = try fixture.started()
        live.tick("back-squat", set: 1)
        live.editor?.type(weight: "225")

        live.saveEdit()

        #expect(live.editor == nil)
        let squat = try #require(live.workout.exercises.first { $0.exercise.id == "back-squat" })
        #expect(squat.rows[0].isLogged)
        #expect(squat.rows[0].values.pounds == 225)
        #expect(squat.rows.dropFirst().allSatisfy { !$0.isLogged })
    }

    /// Closed without ✓, nothing is kept and nothing logged.
    @Test func closingItLogsNothing() throws {
        let (_, live) = try fixture.started()
        live.tick("back-squat", set: 1)
        live.editor?.type(weight: "225")

        live.cancelEdit()

        #expect(try fixture.store.openWorkout()?.sets == [])
    }

    /// A tap on the weight itself still only keeps it: the set waits for its tick.
    @Test func aTapOnTheWeightDoesNotLog() throws {
        let (_, live) = try fixture.started()
        live.edit("back-squat", set: 1)
        live.editor?.type(weight: "225")

        live.saveEdit()

        let squat = try #require(live.workout.exercises.first { $0.exercise.id == "back-squat" })
        #expect(!squat.rows[0].isLogged)
    }

    /// Logged from the editor, the set plays the log's tap, as a tick does.
    @Test func loggingFromTheEditorIsFelt() throws {
        let (_, live) = try fixture.started()
        live.tick("back-squat", set: 1)
        live.editor?.type(weight: "225")

        live.saveEdit()

        #expect(live.felt?.tap == WorkoutMoment.setLogged.tap)
    }

    /// A write that fails is said, the editor stays, and nothing is logged.
    @Test func aFailedKeepLogsNothing() throws {
        let failing = FailingStorage(fixture.store)
        let (_, live) = try fixture.started(failing)
        live.tick("back-squat", set: 1)
        live.editor?.type(weight: "225")
        failing.failsWrites = true

        live.saveEdit()

        #expect(live.failureTitle == "Could not keep the set")
        #expect(live.editor != nil)
        #expect(try fixture.store.openWorkout()?.sets == [])
    }
}
