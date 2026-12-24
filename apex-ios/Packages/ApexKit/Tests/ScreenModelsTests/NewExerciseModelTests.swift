import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// New exercise (exercises-decisions r9a, r10a, r10b, r12a, 17a, 19a; plan 2026-12-02-all-exercises, rules 8 and
/// 9): the form opened by All exercises' +, "Already in your list" as a name is typed, the two duplicate alerts on
/// ✓, and the write. The run is the sample Pillars from Monday 2026-08-03, seen on Thursday 2026-08-20.
struct NewExerciseModelTests: ProgressTesting {
    let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
        try fixture.store.startRun(of: "pillars", on: day("2026-08-03"))
    }

    private func list(_ storage: (any AppStorage)? = nil) -> AllExercisesModel {
        home(storage).programs.allExercises()
    }

    private func opened(_ list: AllExercisesModel) throws -> NewExerciseModel {
        list.openNewExercise()
        return try #require(list.newExercise)
    }

    private func rows(_ list: AllExercisesModel) -> [ExerciseRow] { list.sections.flatMap(\.rows) }

    @Test func itOpensEmptyAndCannotBeKeptUntilItHasAName() throws {
        let form = try opened(list())
        #expect(
            form.draft.name.isEmpty && form.draft.muscles.isEmpty && form.draft.equipment == nil
                && form.draft.note.isEmpty)
        #expect(form.draft.liftType == .automatic && form.draft.progressionStep == 5)
        #expect(!form.draft.canSave)
        form.draft.name = "   "
        #expect(!form.draft.canSave)
        form.draft.name = "Zottman Curl"
        #expect(form.draft.canSave)
    }

    @Test func matchesStartingWithWhatIsTypedComeFirstThreeThenHowManyMore() throws {
        for name in ["Big Zq Row", "Zq Curl", "Zq Press", "Zq Raise", "Zq Squat"] {
            try fixture.store.add(ExerciseFields(name: name))
        }
        let form = try opened(list())
        form.draft.name = "zq"

        #expect(form.matches.shown.map(\.name) == ["Zq Curl", "Zq Press", "Zq Raise"])
        #expect(form.matches.more == 2)
        #expect(form.matches.moreLine == "2 more. Keep typing to narrow it down.")
    }

    @Test func amongTheRestTheMostRecentlyLoggedComesFirstAndSaysWhen() throws {
        try squat(week: 2, on: "2026-08-17", 285)
        let form = try opened(list())
        form.draft.name = "Squat"

        let first = try #require(form.matches.shown.first)
        #expect(first.name == "Back Squat")
        #expect(first.line == "Mon")
        #expect(form.matches.shown.dropFirst().allSatisfy { $0.line == "Not logged yet" })
    }

    @Test func anArchivedMatchIsListedLastAndTaggedArchived() throws {
        try fixture.store.archive(try fixture.store.add(ExerciseFields(name: "Zq Fly")), on: day("2026-08-19"))
        try fixture.store.add(ExerciseFields(name: "Zq Row"))
        let form = try opened(list())
        form.draft.name = "Zq"

        #expect(form.matches.shown.map(\.name) == ["Zq Row", "Zq Fly"])
        #expect(form.matches.shown.map(\.isArchived) == [false, true])
        #expect(form.matches.more == 0 && form.matches.moreLine == nil)
    }

    @Test func nothingTypedShowsNoMatches() throws {
        let form = try opened(list())
        #expect(form.matches.shown.isEmpty && form.matches.more == 0)
    }

    @Test func aNewNameIsKeptWithWhatTheFormSaysAndListedAtOnce() throws {
        let list = list()
        let form = try opened(list)
        form.draft.name = "  Zottman Curl "
        form.draft.toggle(.chest)
        form.draft.toggle(.frontDelts)
        form.draft.toggle(.frontDelts)
        form.draft.equipment = .machine
        form.draft.liftType = .accessory
        form.draft.progressionStep = 2.5
        form.draft.note = "Seat on 4"
        form.save()

        #expect(list.newExercise == nil)
        let added = try #require(try fixture.store.exercises().added.first)
        #expect(added.name == "Zottman Curl" && added.muscles == [.chest] && added.equipment == .machine)
        #expect(added.liftType == .accessory && added.progressionStep == 2.5 && added.note == "Seat on 4")
        #expect(rows(list).contains { $0.id == added.id && $0.line == "Not logged yet" })
    }

    @Test func anEmptyNoteIsKeptAsNone() throws {
        let form = try opened(list())
        form.draft.name = "Zottman Curl"
        form.draft.note = "  "
        form.save()
        #expect(try fixture.store.exercises().added.first?.note == nil)
    }

    @Test func theSameNameAsOneInTheListAsksFirstAndAddAnywayKeepsASecond() throws {
        try squat(week: 2, on: "2026-08-17", 285)
        let list = list()
        let form = try opened(list)
        form.draft.name = "back squat "
        form.save()

        let duplicate = try #require(form.duplicate)
        #expect(duplicate.title == "Back Squat already exists")
        #expect(duplicate.message == "Logged Mon. Open it, or add a second Back Squat.")
        #expect(duplicate.keep == "Open Back Squat")
        #expect(try fixture.store.exercises().added.isEmpty)

        form.addAnyway()
        #expect(list.newExercise == nil)
        #expect(try fixture.store.exercises().added.map(\.name) == ["back squat"])
    }

    @Test func oneNeverLoggedSaysSo() throws {
        try fixture.store.add(ExerciseFields(name: "Deadlift"))
        let form = try opened(list())
        form.draft.name = "Deadlift"
        form.save()
        #expect(form.duplicate?.message == "Not logged yet. Open it, or add a second Deadlift.")
    }

    @Test func openClosesTheFormAndAddsNothing() throws {
        try fixture.store.add(ExerciseFields(name: "Deadlift"))
        let list = list()
        let form = try opened(list)
        form.draft.name = "Deadlift"
        form.save()
        form.keepDuplicate(try #require(form.duplicate))
        #expect(list.newExercise == nil)
        #expect(try fixture.store.exercises().added.count == 1)
    }

    @Test func theSameNameAsAnArchivedOneOffersToBringItBack() throws {
        let id = try fixture.store.add(ExerciseFields(name: "Zq Pallof"))
        try fixture.store.archive(id, on: day("2026-07-02"))
        let list = list()
        let form = try opened(list)
        form.draft.name = "Zq Pallof"
        form.save()

        let duplicate = try #require(form.duplicate)
        #expect(duplicate.title == "Zq Pallof is archived")
        #expect(duplicate.message == "Archived Jul 2. Bring it back with its history, or add a new Zq Pallof.")
        #expect(duplicate.keep == "Unarchive Zq Pallof")

        form.keepDuplicate(try #require(form.duplicate))
        #expect(list.newExercise == nil)
        #expect(try fixture.store.exercises().archived.isEmpty)
        #expect(try fixture.store.exercises().added.count == 1)
        #expect(rows(list).contains { $0.id == id })
    }

    @Test func aFailedSaveIsSaidAndTheFormStays() throws {
        let storage = FailingStorage(fixture.store)
        let list = list(storage)
        let form = try opened(list)
        form.draft.name = "Zottman Curl"
        storage.failsWrites = true
        form.save()

        #expect(form.failure != nil)
        #expect(list.newExercise === form)
        #expect(form.draft.name == "Zottman Curl")
    }

    @Test func openAndAMatchTappedOpenTheExerciseDetailOverTheList() throws {
        let progress = home().programs.progress()
        progress.openAllExercises()
        guard case .allExercises(let list)? = progress.path.first else {
            Issue.record("nothing pushed: \(progress.path)")
            return
        }
        let form = try opened(list)
        form.draft.name = "Back Squat"
        form.save()
        form.keepDuplicate(try #require(form.duplicate))
        #expect(list.newExercise == nil)
        guard case .exercise(_, nil)? = progress.path.last else {
            Issue.record("Open opened nothing: \(progress.path)")
            return
        }

        progress.path = [.allExercises(list)]
        let again = try opened(list)
        again.draft.name = "Squat"
        again.openMatch(try #require(again.matches.shown.first).id)
        #expect(list.newExercise == nil)
        guard case .exercise(_, nil)? = progress.path.last else {
            Issue.record("the match opened nothing: \(progress.path)")
            return
        }
    }

    @Test func aNameWithAnArchivedAndAnActiveTwinAsksAboutTheActiveOne() throws {
        try fixture.store.archive(try fixture.store.add(ExerciseFields(name: "Zq Fly")), on: day("2026-07-02"))
        try fixture.store.add(ExerciseFields(name: "Zq Fly"))
        let form = try opened(list())
        form.draft.name = "Zq Fly"
        form.save()
        #expect(form.duplicate?.title == "Zq Fly already exists")
    }
}
