import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Add exercise's list (APEX README, "Workout session, Add exercise"; the live demo's `aRow`, `aHead` and `SORTS`):
/// the filter and the order from its Filter page, and the README's rows. Against the real store in memory
/// (`LiveFixture`: Upper Strength · Heavy Pull on Thursday 2026-08-20).
struct ExercisePickerTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    /// A finished workout `daysAgo` days before today, holding `sets` (an exercise's, by set number).
    private func done(daysAgo: Int, week: Int, _ sets: [String: [Int: SetValues]]) throws {
        try fixture.store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
        let then = fixture.clock.now.addingTimeInterval(-Double(daysAgo) * 86_400)
        try fixture.store.startWorkout(week: week, sessionID: "upper-strength-heavy-pull", at: then, in: .gmt)
        for (id, values) in sets {
            for (number, set) in values {
                try fixture.store.logSet(exerciseID: id, number: number, values: set, at: then, in: .gmt)
            }
        }
        try fixture.store.finishWorkout(at: then.addingTimeInterval(3600))
    }

    private func picker() throws -> (LiveWorkoutModel, ExercisePicker) {
        let (_, live) = try fixture.started()
        live.openAdd()
        return (live, try #require(live.picker))
    }

    private func rows(_ picker: ExercisePicker) -> [ExercisePicker.Row] { picker.list.flatMap(\.rows) }

    private func row(_ id: String, _ picker: ExercisePicker) throws -> ExercisePicker.Row {
        try #require(rows(picker).first { $0.id == id })
    }

    @Test func recentListsNewestFirstNeverDoneAfterAndTheWorkoutsOwnLast() throws {
        try done(daysAgo: 14, week: 1, ["lat-pulldown": [1: SetValues(pounds: 100, reps: 10)]])
        try done(daysAgo: 7, week: 2, ["face-pulls": [1: SetValues(pounds: 30, reps: 15)]])
        let (live, picker) = try picker()

        #expect(picker.order == .recent)
        #expect(picker.list.count == 1)
        #expect(picker.list.first?.label == "All exercises")
        #expect(picker.list.first?.note == "Recent")
        let ids = rows(picker).map(\.id)
        #expect(ids.prefix(2) == ["face-pulls", "lat-pulldown"])
        let held = Set(live.workout.exercises.map(\.exercise.id))
        #expect(Set(ids.suffix(held.count)) == held)
        let never = ids.dropFirst(2).dropLast(held.count)
        let history = Dictionary(uniqueKeysWithValues: rows(picker).map { ($0.id, $0.history) })
        #expect(!never.isEmpty && never.allSatisfy { history[$0] == "Never done" })
    }

    @Test func aToZHasALabelPerLetter() throws {
        var (_, picker) = try picker()
        picker.order = .aToZ
        #expect(picker.list.allSatisfy { $0.note == nil })
        // `#`, for a name that starts with no letter, comes last, as All exercises' index draws it.
        #expect(Set(picker.list.map(\.label)).count == picker.list.count)
        for section in picker.list where section.label != "#" {
            #expect(section.rows.allSatisfy { $0.name.uppercased().hasPrefix(section.label) })
        }
        let names = picker.list.filter { $0.label != "#" }.flatMap(\.rows).map(\.name)
        #expect(!names.isEmpty && names == names.sorted { $0.lowercased() < $1.lowercased() })
    }

    @Test func mostDoneCountsWorkoutsNotSets() throws {
        let many = [1: SetValues(pounds: 30, reps: 15), 2: SetValues(pounds: 30, reps: 15), 3: SetValues(reps: 15)]
        try done(daysAgo: 14, week: 1, ["lat-pulldown": [1: SetValues(pounds: 100, reps: 10)]])
        try done(daysAgo: 7, week: 2, ["lat-pulldown": [1: SetValues(pounds: 100, reps: 10)], "face-pulls": many])
        var (_, picker) = try picker()
        picker.order = .mostDone

        #expect(picker.list.first?.note == "Most done")
        #expect(rows(picker).prefix(2).map(\.id) == ["lat-pulldown", "face-pulls"])
    }

    @Test func theFilterNarrowsEveryOrderAndTheLabelNamesIt() throws {
        var (_, picker) = try picker()
        picker.filter = ExerciseFilter(bodyPart: .chest)
        for order in ExercisePicker.Order.allCases {
            picker.order = order
            let names = rows(picker).map(\.name)
            #expect(!names.isEmpty)
            #expect(names.contains("Bench Press"))
            #expect(!names.contains("Lat Pulldown (Cable)"))
        }
        picker.order = .recent
        #expect(picker.list.first?.label == "All chest")
    }

    @Test func aFilterNothingPassesKeepsItsLabelWithNoRows() throws {
        var (_, picker) = try picker()
        picker.search = "zzz"
        #expect(picker.list.map(\.label) == ["All exercises"])
        #expect(picker.list.first?.rows.isEmpty == true)
    }

    @Test func aChangedSortDoesNotLightTheDot() throws {
        var (_, picker) = try picker()
        picker.order = .mostDone
        #expect(!picker.filter.isOn)
        picker.filter = ExerciseFilter(equipment: .cable)
        #expect(picker.filter.isOn)
    }

    @Test func searchCoversEveryRowWhateverTheOrder() throws {
        var (live, picker) = try picker()
        picker.search = "row"
        let inWorkout = live.workout.exercises.map(\.exercise).filter { $0.name.lowercased().contains("row") }
        #expect(!inWorkout.isEmpty)
        for order in ExercisePicker.Order.allCases {
            picker.order = order
            let names = rows(picker).map(\.name)
            #expect(!names.isEmpty && names.allSatisfy { $0.lowercased().contains("row") })
            #expect(inWorkout.allSatisfy { names.contains($0.name) })
        }
    }

    @Test func aRowSaysItsEquipmentWhenAndItsLastSets() throws {
        let sets = [1: SetValues(pounds: 135, reps: 8), 2: SetValues(pounds: 135, reps: 8)]
        try done(daysAgo: 14, week: 1, ["lat-pulldown": sets])
        let (_, picker) = try picker()
        #expect(try row("lat-pulldown", picker).line == "Cable · 2 weeks ago")
        #expect(try row("lat-pulldown", picker).history == "2 × 135 lb × 8")
        #expect(try row("face-pulls", picker).line == "Cable")
        #expect(try row("face-pulls", picker).history == "Never done")
    }

    @Test func aPickedRowSaysWhatYouWillGet() throws {
        let sets = [
            1: SetValues(pounds: 135, reps: 8), 2: SetValues(pounds: 135, reps: 8), 3: SetValues(pounds: 135, reps: 7),
        ]
        try done(daysAgo: 7, week: 2, ["lat-pulldown": sets])
        let (live, _) = try picker()
        live.pickRow("lat-pulldown")
        var picked = try row("lat-pulldown", try #require(live.picker))
        #expect(picked.isPicked)
        #expect(picked.line == "3 sets of 8 at 135 lb, from last time")
        #expect(picked.history == nil)

        live.pickRow("face-pulls")
        picked = try row("face-pulls", try #require(live.picker))
        #expect(picked.line == "Never done, you fill in the first set")
        #expect(try !row("lat-pulldown", try #require(live.picker)).isPicked)
    }

    /// A load added to the body is signed, as the demo's Chest Dip ("3 sets of 8 at +25 lb"); its history line,
    /// a record of sets, keeps the plain number (issue 375, B3). Picked in a workout without a program, where the
    /// pull-up is not already in today's.
    @Test func aPickedRowOfALoadAddedToTheBodySignsIt() throws {
        let sets = [1: SetValues(pounds: 45, reps: 5), 2: SetValues(pounds: 45, reps: 5)]
        try done(daysAgo: 7, week: 2, ["weighted-pull-up": sets])
        let app = fixture.appWithNoProgram()
        app.home.logWithoutProgram()
        let live = try #require(app.workout.live)
        live.openAdd()
        #expect(try row("weighted-pull-up", try #require(live.picker)).history == "2 × 45 lb × 5")
        live.pickRow("weighted-pull-up")
        #expect(try row("weighted-pull-up", try #require(live.picker)).line == "2 sets of 5 at +45 lb, from last time")
    }

    /// A timed set reads as a clock, with its weight when it has one; a set with no weight has no "at".
    @Test func aTimedOrBodyweightRowSaysItsOwnAmount() throws {
        let carry = [1: SetValues(pounds: 70, seconds: 45), 2: SetValues(pounds: 70, seconds: 40)]
        let dips = [1: SetValues(reps: 12), 2: SetValues(reps: 10)]
        try done(daysAgo: 3, week: 1, ["farmers-carry": carry, "dips": dips])
        let (live, picker) = try picker()
        #expect(try row("farmers-carry", picker).history == "2 × 70 lb × 0:45")
        #expect(try row("dips", picker).history == "2 × 12")
        live.pickRow("farmers-carry")
        #expect(try row("farmers-carry", try #require(live.picker)).line == "2 sets of 0:45 at 70 lb, from last time")
        live.pickRow("dips")
        #expect(try row("dips", try #require(live.picker)).line == "2 sets of 12, from last time")
    }

    /// Done on the same day, Recent puts them A to Z.
    @Test func recentPutsADaysExercisesAToZ() throws {
        let set = [1: SetValues(pounds: 50, reps: 10)]
        try done(daysAgo: 2, week: 1, ["tricep-pushdown": set, "face-pulls": set, "lat-pulldown": set])
        let (_, picker) = try picker()
        #expect(rows(picker).prefix(3).map(\.id) == ["face-pulls", "lat-pulldown", "tricep-pushdown"])
    }

    @Test func nothingFoundSaysWhetherTheFilterOrTheSearchFoundNothing() throws {
        var (_, picker) = try picker()
        picker.search = "zzz"
        #expect(picker.emptyLine == "No exercises match this search.")
        picker.filter = ExerciseFilter(bodyPart: .chest)
        #expect(picker.emptyLine == "No exercises match this filter.")
    }

    @Test func aRowAlreadyInTheWorkoutSaysSoAndPicksNothing() throws {
        let (live, picker) = try picker()
        let inWorkout = try row("barbell-row", picker)
        #expect(inWorkout.isInWorkout)
        #expect(inWorkout.history == "Already in today’s workout")
        #expect(inWorkout.line == "Barbell")
        live.pickRow("barbell-row")
        #expect(live.picker?.picked == nil)
    }

    @Test func theAgoIsWrittenAsTheDemoWritesIt() {
        #expect(
            [0, 1, 3, 7, 13, 14, 21, 30, 31].map(ExercisePicker.ago)
                == [
                    "today", "yesterday", "3 days ago", "last week", "last week", "2 weeks ago", "3 weeks ago",
                    "4 weeks ago", "over a month ago",
                ])
    }

    @Test func openingTheFilterLetsThePickGo() throws {
        let (live, _) = try picker()
        live.pickRow("lat-pulldown")
        var picker = try #require(live.picker)
        picker.openFilter()
        #expect(picker.picked == nil)
    }

    // MARK: Swap's Suggested

    /// Swap's Suggested (plan 1, PR 3; the rule is `SwapSuggestions`'): what stands in for Barbell Row, the most
    /// recently done first, with why it fits and its last numbers; a reason reorders it. While he types it is gone
    /// and the list is the search's.
    @Test func suggestedShowsAboveTheListAndHidesWhileTyping() throws {
        try done(daysAgo: 14, week: 1, ["lat-pulldown": [1: SetValues(pounds: 100, reps: 10)]])
        let (_, live) = try fixture.started()
        live.swapTapped("barbell-row")
        var picker = try #require(live.picker)

        let rows = picker.suggested.map { [$0.id, $0.name, $0.why, $0.last, $0.when ?? "–"] }
        #expect(
            rows == [
                ["lat-pulldown", "Lat Pulldown (Cable)", "Same muscles · cable", "100 lb × 10", "2 weeks ago"],
                [
                    "bent-over-row-smith-machine", "Bent-Over Row (Smith Machine)", "Same muscles · smith machine",
                    "Never done", "–",
                ],
                ["chin-up", "Chin-up", "Same muscles · nothing needed", "Never done", "–"],
                ["hammer-row", "Hammer Row", "Same muscles · machine", "Never done", "–"],
            ])
        #expect(!picker.list.flatMap(\.rows).isEmpty)

        picker.pickReason(.machineBusy)
        #expect(
            picker.suggested.map(\.id) == ["lat-pulldown", "bent-over-row-smith-machine", "chin-up", "inverted-row"])

        picker.search = "row"
        #expect(picker.suggested.isEmpty)
        #expect(picker.list.flatMap(\.rows).contains { $0.id == "hammer-row" })
        picker.search = " "
        #expect(!picker.suggested.isEmpty)
    }

    @Test func addExerciseHasNoSuggested() throws {
        let (_, picker) = try picker()
        #expect(picker.suggested.isEmpty)
    }
}
