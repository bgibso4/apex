import Core
import Foundation
import ScreenModels
import Store
import Training

/// The History demo's sample, written through the real store (`design/export/app/history.dc.html`, its `gen`):
/// Foundations from Mon, Jul 6, then Pillars from Mon, Aug 3, every session done on its day up to Wed, Sep 23,
/// but Aug 7, Sep 15 and Sep 21; Monday Sep 21's squat done Tuesday at 6:10 AM and Tuesday's own session at
/// 6:40 PM (9b); a PR on each of the demo's PR days (its `PRD`) but Fri Sep 18, whose session holds nothing that
/// takes a weight; two sets short on a day whose date divides by 4. Every set of reps of an exercise that takes a
/// weight is 5 at one weight an exercise, raised 5 lb on its PR day, so a record is set then and only
/// then (`HistoryFixtureTests` holds the days). Its runs are written apart (`writeRuns`), by the states that show
/// them, so no other screen's picture moves.
enum HistoryFixture {
    private static let foundationsStart = Day.fixture("2026-07-06")
    static let pillarsStart = Day.fixture("2026-08-03")
    static let last = Day.fixture("2026-09-23")
    static let missed = Set(["2026-08-07", "2026-09-15", "2026-09-21"].map(Day.fixture))
    /// The demo's `PRD`: on that day, the session's first and second exercise of reps with a weight that set a record.
    private static let records: [String: [Int]] = [
        "2026-07-29": [0], "2026-08-11": [0], "2026-08-13": [1], "2026-08-15": [0], "2026-08-17": [0, 1],
        "2026-08-27": [1], "2026-09-10": [0, 1], "2026-09-14": [0], "2026-09-21": [0],
    ]
    private static let twoADay = Day.fixture("2026-09-22")
    /// The Program summary's days of rep records, after History's last day: the session's first exercise of reps
    /// ends on a heavier triple, 5 lb over its weight (a record for 3 reps, never an est. 1RM).
    private static let triples = Set(
        ["2026-10-05", "2026-10-06", "2026-10-08", "2026-10-09", "2026-10-10"].map(Day.fixture))

    /// Writes the sample into `store`, on `programs` (`Program.samplesForHistory`), through `end`, with no workout on
    /// the days `missed` and two on `twoADay` (the Monday before it done that morning). History's dates unless
    /// given; Calendar's demo gives its own (`calendar()`). `forSummary` adds what only the Program summary shows:
    /// every protocol ticked, but the post-workout ones on a day whose date divides by 3 and the last warm-up on one
    /// that divides by 7, and the rep records of `triples`.
    static func write(
        into store: Store,
        programs: [Program],
        through end: Day = last,
        missed: Set<Day> = missed,
        twoADay: Day = twoADay,
        forSummary: Bool = false
    ) throws {
        var writer = Writer(store: store, forSummary: forSummary)
        for (id, first, end) in [
            ("foundations", foundationsStart, pillarsStart.adding(days: -1)), ("pillars", pillarsStart, end),
        ] {
            guard let program = programs.first(where: { $0.id == id }) else { fatalError("No sample \(id)") }
            try store.startRun(of: id, on: first)
            var day = first
            while day <= end {
                let week = day.days(since: first) / 7 + 1
                if day == twoADay, let squat = program.sessions(on: .monday).first {
                    // Monday's session, done the next morning, then the day's own in the evening (9b).
                    let monday = day.adding(days: -1).iso
                    try writer.done(squat, week: week, of: program, on: day, at: 6 * 60 + 10, records: monday)
                    for session in program.sessions(on: day.weekday) {
                        try writer.done(session, week: week, of: program, on: day, at: 18 * 60 + 40)
                    }
                } else if !missed.contains(day) {
                    for session in program.sessions(on: day.weekday) {
                        let short = (Int(day.iso.suffix(2)) ?? 1).isMultiple(of: 4)
                        try writer.done(session, week: week, of: program, on: day, short: short)
                    }
                }
                day = day.adding(days: 1)
            }
        }
    }

    /// Logs workouts, keeping each exercise's weight from one to the next.
    private struct Writer {
        let store: Store
        let forSummary: Bool
        var weights: [Exercise.ID: Double] = [:]

        /// Does `session` of `week` on `day` at `minutes` past midnight (7:00 by default), every planned set
        /// logged but the last two when `short`, finished 55 minutes later.
        mutating func done(
            _ session: Program.Session,
            week: Int,
            of program: Program,
            on day: Day,
            at minutes: Int = 7 * 60,
            short: Bool = false,
            records: String? = nil
        ) throws {
            let midnight = try Date("\(day.iso)T00:00:00Z", strategy: .iso8601)
            let start = midnight.addingTimeInterval(Double(minutes) * 60)
            try store.startWorkout(week: week, sessionID: session.id, at: start, in: .gmt)
            let planned = program.planned(session, inWeek: week).flatMap(\.members)
            let raised = HistoryFixture.records[records ?? day.iso] ?? []
            var sets: [LoggedSet] = []
            var ofReps = 0
            for exercise in planned {
                let id = exercise.exercise.id
                if case .reps = exercise.amount, exercise.exercise.takesWeight {
                    if raised.contains(ofReps) { weights[id, default: 100] += 5 }
                    ofReps += 1
                }
                for number in 1...exercise.sets {
                    sets.append(LoggedSet(exerciseID: id, number: number, values: values(of: exercise), loggedAt: nil))
                }
            }
            if forSummary {
                try summaryExtras(session, on: day, sets: &sets, at: start)
            }
            for (index, set) in sets.dropLast(short ? 2 : 0).enumerated() {
                try store.logSet(
                    exerciseID: set.exerciseID,
                    number: set.number,
                    values: set.values,
                    at: start.addingTimeInterval(Double(index) * 60),
                    in: .gmt
                )
            }
            try store.finishWorkout(at: start.addingTimeInterval(55 * 60))
        }

        /// The Program summary's ticks and, on a day of `triples`, the heavier triple.
        private func summaryExtras(
            _ session: Program.Session, on day: Day, sets: inout [LoggedSet], at start: Date
        ) throws {
            let date = Int(day.iso.suffix(2)) ?? 1
            let warmUp = date.isMultiple(of: 7) ? session.warmUp.dropLast() : session.warmUp[...]
            let ticks =
                warmUp.map { ProtocolTick(.warmUp, $0.name) }
                + (date.isMultiple(of: 3) ? [] : session.postWorkout.map { ProtocolTick(.postWorkout, $0.name) })
            for tick in ticks {
                try store.tick(tick, at: start, in: .gmt)
            }
            guard HistoryFixture.triples.contains(day),
                let first = sets.first(where: { $0.values.reps == 5 && $0.values.pounds != nil }),
                let last = sets.lastIndex(where: { $0.exerciseID == first.exerciseID }),
                let pounds = first.values.pounds
            else { return }
            sets[last] = LoggedSet(
                exerciseID: first.exerciseID,
                number: sets[last].number,
                values: SetValues(pounds: pounds + 5, reps: 3),
                loggedAt: nil
            )
        }

        private func values(of exercise: PlannedExercise) -> SetValues {
            switch exercise.amount {
            // An exercise that takes no weight (Hip CARs, Pull-up, Leg Curl, … as the sample defines them) is logged
            // with none, as the app never asks it for one.
            case .reps where !exercise.exercise.takesWeight: SetValues(reps: 5)
            case .reps: SetValues(pounds: weights[exercise.exercise.id, default: 100], reps: 5)
            case .seconds(let seconds): SetValues(seconds: seconds)
            // The History sample holds no set to failure; a hold of 45 s would stand for one.
            case .toFailure: SetValues(seconds: 45)
            case .meters(let meters): SetValues(meters: meters)
            case .round: SetValues(reps: 1)
            }
        }
    }
}

extension DesignedState {
    /// A state drawn from the History demo's sample: History's, or Calendar's.
    @MainActor func fromHistorySample() -> AppModel {
        self == .historyList || self == .historyFilter ? history() : calendar()
    }

    /// The History demo as it opens (design/export/app/history.dc.html): pushed over Home on the Thursday its sample
    /// is drawn on, Sep 24, with every workout of that sample (`HistoryFixture`); for `history.filter`, with its filter
    /// sheet open.
    @MainActor private func history() -> AppModel {
        let programs = ProgramsModel.samples(programs: Program.samplesForHistory, today: .fixture("2026-09-24")) {
            try HistoryFixture.write(into: $0, programs: Program.samplesForHistory)
            try HistoryFixture.writeRuns(into: $0)
        }
        let history = programs.history()
        // The demo's filter button: the sheet open, Body part open, nothing picked.
        history.isFiltering = self == .historyFilter
        return AppModel(home: HomeModel(programs: programs, path: [.history(history)]))
    }

    /// The Calendar demo as it opens (design/export/app/calendar.dc.html): pushed over Home on its Thursday, Aug 20,
    /// over the History sample through the day before, with the Calendar demo's missed days (Fri Aug 7 and Mon Aug 17)
    /// and its two-session day (Tue Aug 18: Monday's squat that morning, Tuesday's own that evening); for
    /// `calendar.otherMonth`, after ›; for a day state, the demo's day chip picked (`pickedInCalendar`). For
    /// `calendar.endedRun` (issue 234), Pillars ended on Tue Aug 18 and its missed Monday picked: an ended run's day
    /// planned and never logged, built here so the sample stays as it is.
    @MainActor private func calendar() -> AppModel {
        let today = Day.mockToday
        let programs = ProgramsModel.samples(programs: Program.samplesForHistory, today: today) {
            try HistoryFixture.write(
                into: $0,
                programs: Program.samplesForHistory,
                through: today.adding(days: -1),
                missed: [.fixture("2026-08-07"), .fixture("2026-08-17")],
                twoADay: .fixture("2026-08-18")
            )
            try HistoryFixture.writeRuns(
                into: $0, through: today.adding(days: -1), missed: [.fixture("2026-08-07"), .fixture("2026-08-17")])
            if self == .calendarEndedRun { try $0.endRun(on: .fixture("2026-08-18")) }
        }
        let home = HomeModel(programs: programs, recovery: SampleRecovery())
        home.openCalendar()
        if case .calendar(let calendar) = home.path.last {
            if self == .calendarOtherMonth { calendar.next() }
            if let picked = pickedInCalendar { calendar.pick(.fixture(picked)) }
        }
        return AppModel(home: home)
    }
}

extension DesignedState {
    /// The Program Summary Demo (design/export/app/summary.dc.html): the History sample's Pillars done to its last
    /// day, Sunday Oct 18, seen the Monday after, its summary opened from Home's program-complete card. Ended
    /// (summaryEnded.dc.html): the same sample to Wednesday Aug 19 and the run ended on Thursday Aug 20, the day the
    /// mocks are drawn on, its summary opened from Home's ended card two days later. The numbers are the sample's,
    /// not the demo's. In kilograms (`summary.kilograms`): the finished run's, with the Weight setting at kg.
    @MainActor func summary() -> AppModel {
        let ended = self == .summaryEnded
        let today = Day.fixture(ended ? "2026-08-22" : "2026-10-19")
        let last = Day.fixture(ended ? "2026-08-19" : "2026-10-18")
        let programs = ProgramsModel.samples(programs: Program.samplesForHistory, today: today) {
            try HistoryFixture.write(into: $0, programs: Program.samplesForHistory, through: last, forSummary: true)
            try HistoryFixture.writeRuns(into: $0, through: last)  // the Cardio section's

            if ended { try $0.endRun(on: .mockToday) }
            if self == .summaryKilograms { try $0.setWeightUnit(.kilograms) }
        }
        let home = HomeModel(programs: programs, recovery: SampleRecovery())
        home.openSummary()
        guard case .summary(let summary) = home.path.last else {
            fatalError("The fixture summary did not open: \(home.path)")
        }
        // The demo's Show 2 more, tapped.
        summary.recordsExpanded = self == .summaryRecordsExpanded
        return AppModel(home: home)
    }

    /// The Progress demo as it opens (design/export/app/progress.dc.html): the Progress tab on History's Thursday,
    /// Sep 24, over History's sample, where the demo draws eighteen months over seven programs (plan
    /// 2026-12-02-progress: one sample history, so the numbers are the sample's); for a chip's state, its chip
    /// picked; for `progress.recordsOpen`, Show all tapped. A kilograms state is its pounds state with the Weight
    /// setting at kg: `progress.kilograms` the tab as it opens, `exercise.kilograms` Back Squat's Exercise detail.
    @MainActor func progress() -> AppModel {
        let programs = ProgramsModel.samples(programs: Program.samplesForHistory, today: .fixture("2026-09-24")) {
            // With what the Program summary's sample adds: protocols ticked, efforts rated and rep records.
            try HistoryFixture.write(into: $0, programs: Program.samplesForHistory, forSummary: true)
            try exercisesAddedAndArchived(in: $0)
        }
        let app = AppModel(selectedTab: .progress, home: HomeModel(programs: programs))
        // The tab reads when first shown: shown here, so the demo's taps land on a page.
        app.progress.appear()
        switch self {
        case .progressProgram: app.progress.pick(.program)
        case .progressYear: app.progress.pick(.year)
        case .progressAll: app.progress.pick(.all)
        case .progressRecordsOpen: app.progress.toggleRecords()
        // All exercises, pushed from the card (plan 2026-12-02-all-exercises); its filter open on All; New exercise
        // with "Press" typed (the demo's switch).
        case .exercisesList, .exercisesFilter, .exercisesNewMatches:
            app.progress.openAllExercises()
            guard case .allExercises(let exercises)? = app.progress.path.first else { break }
            if self == .exercisesFilter { exercises.isFiltering = true }
            if self == .exercisesNewMatches {
                exercises.openNewExercise()
                exercises.newExercise?.draft.name = "Press"
            }
        case .exerciseMain, .exerciseWhatIs, .exerciseAccessory, .exerciseLongName, .exerciseEdit, .exerciseSetMax,
            .exerciseSetByHand, .exerciseArchiveAsk, .exerciseAddLink, .exercisesArchived, .exerciseKilograms:
            openExercise(on: app.progress)
        default: break
        }
        return app
    }
}

extension DesignedState {
    /// Exercise detail: Back Squat's tile (`openSquat`), or opened from All exercises' row: Hammer Curl (the Accessory demo), the Long Name demo's
    /// exercise, Back Squat (whose ••• Archive is tapped once it is shown: `openSystemDialog`); or the Archived screen.
    @MainActor private func openExercise(on progress: ProgressModel) {
        // Every exercise state but these four opens on Back Squat's tile.
        if ![.exerciseAccessory, .exerciseArchiveAsk, .exerciseLongName, .exercisesArchived].contains(self) {
            openSquat(on: progress)
            if case .exercise(let detail, nil) = progress.path.last { openSheet(over: detail) }
            return
        }
        progress.openAllExercises()
        guard case .allExercises(let exercises)? = progress.path.first else { return }
        switch self {
        case .exerciseAccessory: exercises.open("hammer-curl")
        case .exerciseArchiveAsk: exercises.open("back-squat")
        case .exerciseLongName:
            guard let id = exercises.sections.flatMap(\.rows).first(where: { $0.name == Self.longName })?.id
            else { return }
            exercises.open(id)
        default: exercises.openArchived()
        }
    }

    /// Edit exercise's sheet, Set est. 1RM's with the mock's 320 typed (e2a), or Add link's, empty, over Back Squat.
    @MainActor private func openSheet(over detail: ExerciseDetailModel) {
        switch self {
        case .exerciseEdit: detail.openEdit()
        case .exerciseSetMax:
            detail.openSetMax()
            detail.settingMax?.draft = "320"
        case .exerciseAddLink: detail.openAddLink()
        default: break
        }
    }

    /// The Long Name demo's exercise (46a): an added one, so it has no history.
    private static let longName = "Single-Arm Dumbbell Romanian Deadlift"

    /// What the exercise states add to the sample: the Long Name demo's exercise; Back Squat's note (Exercise detail
    /// and Edit exercise) and Resources' links (Exercise detail, under the fold); and for the Archived screen Back
    /// Squat archived the day before and Hammer Curl in July; for a kilograms state, the Weight setting at kg.
    private func exercisesAddedAndArchived(in store: Store) throws {
        if [.progressKilograms, .exerciseKilograms].contains(self) { try store.setWeightUnit(.kilograms) }
        if self == .exerciseLongName { try store.add(ExerciseFields(name: Self.longName)) }
        // e3c: 320 set by hand after the sample's last squat, so Now is his.
        if self == .exerciseSetByHand { try store.setEstimatedMax(320, for: "back-squat") }
        // The demo's Back Squat has its note, which Edit exercise shows, and Resources' links under the fold.
        if self == .exerciseMain || self == .exerciseEdit {
            let squat = Exercise.backSquat.fields
            try store.edit(
                "back-squat",
                to: ExerciseFields(
                    name: squat.name,
                    muscles: squat.muscles,
                    equipment: squat.equipment,
                    liftType: squat.liftType,
                    progressionStep: squat.progressionStep,
                    note: "Heels elevated on the wedge. Belt on from 275. Brace before the unrack, not after."
                ))
        }
        if self == .exerciseMain {
            let addresses = [
                "https://www.youtube.com/watch?v=bEv6CCg2BC8", "https://www.instagram.com/reel/Cq7d1Lk2",
                "https://www.strongerbyscience.com/how-to-squat",
            ]
            // A second apart, so their order is the same in every picture.
            for (place, address) in addresses.enumerated() {
                try store.restoreLink(
                    ExerciseLink(
                        id: UUID(),
                        exerciseID: "back-squat",
                        address: address,
                        title: ResourceLink.title(of: address),
                        added: Date(timeIntervalSince1970: 1_787_000_000 + Double(place))
                    ))
            }
        }
        if self == .exercisesArchived {
            try store.archive("back-squat", on: .fixture("2026-09-23"))
            try store.archive("hammer-curl", on: .fixture("2026-07-02"))
        }
    }

    /// Exercise detail's demo: Back Squat's tile tapped on Progress, its explanation open for What is.
    @MainActor private func openSquat(on progress: ProgressModel) {
        progress.appear()
        guard case .loaded(let page)? = progress.page, let tile = page.lifts.first(where: { $0.id == "back-squat" })
        else { return }
        progress.open(tile)
        if self == .exerciseWhatIs, case .exercise(let detail, nil) = progress.path.last {
            detail.explanationOpen = true
        }
    }

    /// The day the Calendar demo's chip picks for a day state: Done Thu Aug 13, Two sessions Tue Aug 18, Missed Mon
    /// Aug 17, Upcoming Mon Aug 24, Rest Wed Aug 19, Run day Fri Aug 14, Rest + run Sun Aug 16. Nil for any other state.
    var pickedInCalendar: String? {
        switch self {
        case .calendarDone: "2026-08-13"
        case .calendarTwoSessions: "2026-08-18"
        case .calendarMissed: "2026-08-17"
        case .calendarUpcoming: "2026-08-24"
        case .calendarRest: "2026-08-19"
        case .calendarRunDay: "2026-08-14"
        case .calendarRestRun: "2026-08-16"
        case .calendarEndedRun: "2026-08-17"
        default: nil
        }
    }
}

extension DesignedState {
    /// The state's last taps, done once its screen is shown, when they open the system's dialog: ••• Archive on
    /// Exercise detail. Asked for while the page is first built, before the menu's button is in the window, the
    /// dialog was at times never presented (1 picture in 7). Says whether it asked, so a picture waits for it.
    @MainActor public func openSystemDialog(in app: AppModel) -> Bool {
        guard self == .exerciseArchiveAsk, case .exercise(let detail, nil)? = app.progress.path.last else {
            return false
        }
        detail.askToArchive()
        return true
    }
}
