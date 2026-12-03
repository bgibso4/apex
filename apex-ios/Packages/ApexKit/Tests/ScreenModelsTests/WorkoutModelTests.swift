import Core
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The Workout tab at rest, against the real store in memory: the Workout demo's Pillars, started on Monday
/// 2026-08-03, seen on Thursday 2026-08-20 unless a test says another day.
struct WorkoutModelTests {
    private let store: Store
    private let today = Today("2026-08-20")

    init() throws {
        store = try Store(.inMemory)
    }

    private struct NotAWeek: Error {}

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }

    /// The app over the store, on the day `today` says.
    private func app() -> AppModel {
        let today = today
        return AppModel(
            home: HomeModel(programs: ProgramsModel(programs: Program.samples, storage: store) { today.day }))
    }

    /// The app with the demo's run of Pillars.
    private func pillars() throws -> AppModel {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        return app()
    }

    private func content(of model: WorkoutModel) throws -> WorkoutContent {
        guard case .loaded(let content) = model.content else { throw NotAWeek() }
        return content
    }

    private func week(of model: WorkoutModel) throws -> WorkoutWeek {
        guard case .week(let week) = try content(of: model).body else { throw NotAWeek() }
        return week
    }

    /// The mock's Thursday: the tab opens on today's session, with Start Workout and the session laid out.
    @Test func theTabOpensOnTodaysSession() throws {
        let workout = try pillars().workout

        #expect(try content(of: workout).subheader == "Pillars · Week 3 of 11 · Hypertrophy")
        let week = try week(of: workout)
        #expect(week.picked == today.day)
        #expect(
            week.card
                == .session(
                    SessionCard(
                        eyebrow: "Today · Thursday, Aug 20", title: "Upper Strength · Heavy Pull", line: "6 exercises"),
                    .start))
        #expect(week.plan?.sections.map(\.title) == ["Warm-up", "Exercises", "Post-workout"])
        #expect(WorkoutDayCard.Action.start.title == "Start Workout")
    }

    /// This week only, the calendar's seven days from the day the program's week opens on, as Home's This week:
    /// today ringed in blue, a day the run plans a session on ringed when it is ahead and not logged when it is
    /// behind. Nothing says done until a session is recorded.
    @Test func theStripIsThisWeekAsHomeShowsIt() throws {
        let app = try pillars()

        let strip = try week(of: app.workout).strip

        #expect(strip.map(\.letter) == ["S", "M", "T", "W", "T", "F", "S"])
        #expect(strip.map(\.number) == ["16", "17", "18", "19", "20", "21", "22"])
        #expect(strip.map(\.mark) == [.none, .notLogged, .notLogged, .none, .today, .planned, .planned])
        guard case .loaded(.active(let home)) = app.home.program else {
            Issue.record("Home does not show the run")
            return
        }
        #expect(strip == home.week)
    }

    /// Any other session of this week, behind today or ahead, offers Do this today (workout-decisions, Locked
    /// 2026-11-21). Its eyebrow is its day, and one behind today says that nothing was logged on it (the Workout
    /// demo's "· Not logged"; Ben, 2026-11-30, on the days behind reading as the days ahead).
    @Test(arguments: [
        ("2026-08-17", "Monday, Aug 17 · Not logged", "Lower Strength · Squat"),
        ("2026-08-21", "Friday, Aug 21", "Run + Hips"),
    ])
    func anotherSessionOfTheWeekOffersDoThisToday(iso: String, eyebrow: String, name: String) throws {
        let workout = try pillars().workout

        workout.pick(try day(iso))

        let week = try week(of: workout)
        #expect(week.picked == (try day(iso)))
        guard case .session(let card, let action) = week.card else {
            Issue.record("The day's card is not a session's: \(week.card)")
            return
        }
        #expect(card.eyebrow == eyebrow)
        #expect(card.title == name)
        #expect(action == .doToday)
        #expect(action.title == "Do this today")
        #expect(week.plan != nil)
    }

    /// A rest day keeps a quiet card with nothing under it (workout-decisions 4a). Today's says what comes next;
    /// another day's does not.
    @Test func aRestDayHasItsCardAndNothingUnderIt() throws {
        today.iso = "2026-08-19"
        let workout = try pillars().workout

        let wednesday = try week(of: workout)
        #expect(
            wednesday.card
                == .rest(
                    RestDayCard(
                        eyebrow: "Today · Wednesday, Aug 19",
                        line: "Nothing planned",
                        next: RestDayCard.Next(label: "Tomorrow", name: "Upper Strength · Heavy Pull")
                    )))
        #expect(wednesday.plan == nil)

        workout.pick(try day("2026-08-16"))
        let sunday = try week(of: workout)
        #expect(sunday.card == .rest(RestDayCard(eyebrow: "Sunday, Aug 16", line: "Nothing planned", next: nil)))
        #expect(sunday.plan == nil)
    }

    /// A main lift plans its weight from its est. 1RM, read when the app reads again.
    @Test func aMainLiftPlansItsWeightOnceItsMaxIsRead() throws {
        let app = try pillars()
        app.workout.pick(try day("2026-08-17"))
        try store.setEstimatedMax(368, for: "back-squat")

        app.refresh()

        guard case .rows(let rows) = try week(of: app.workout).plan?.sections[1].groups[0] else {
            Issue.record("Monday's exercises do not open with plain rows")
            return
        }
        #expect(rows[0] == PlanRow(name: "Back Squat", amount: "4 × 7 · 260 lb", note: "70.5% · RPE ≤ 8"))
    }

    /// In kilograms the plan reads in kg, rounded to a bar's 2.5 kg: 70.5% of 368 lb is 117.7 kg, 117.5 kg (units
    /// plan, U3). A change in Settings shows when the app reads again.
    @Test func aMainLiftPlansItsWeightInTheWeightSetting() throws {
        let app = try pillars()
        app.workout.pick(try day("2026-08-17"))
        try store.setEstimatedMax(368, for: "back-squat")
        try store.setWeightUnit(.kilograms)

        app.refresh()

        guard case .rows(let rows) = try week(of: app.workout).plan?.sections[1].groups[0] else {
            Issue.record("Monday's exercises do not open with plain rows")
            return
        }
        #expect(rows[0].amount == "4 × 7 · 117.5 kg")
    }

    /// Review focus: a pick lasts the day it was made. The next day the tab opens on today again.
    @Test func aPickLastsTheDayItWasMade() throws {
        let app = try pillars()
        app.workout.pick(try day("2026-08-17"))
        app.refresh()
        #expect(try week(of: app.workout).picked == (try day("2026-08-17")))

        today.iso = "2026-08-21"
        app.refresh()

        let friday = try week(of: app.workout)
        #expect(friday.picked == today.day)
        guard case .session(let card, .start) = friday.card else {
            Issue.record("The tab is not on today's session: \(friday.card)")
            return
        }
        #expect(card.title == "Run + Hips")
    }

    /// Review focus: a day that is not one of this week's seven is not shown. Other weeks belong to Calendar.
    @Test(arguments: ["2026-08-15", "2026-08-23"])
    func aDayOutsideThisWeekIsNotShown(iso: String) throws {
        let workout = try pillars().workout

        workout.pick(try day(iso))

        #expect(try week(of: workout).picked == today.day)
    }

    /// Review: a pick is of the run it was made in. A program started the same day opens on today, not on the day
    /// picked in the one before it.
    @Test func aPickDoesNotOutliveItsRun() throws {
        let app = try pillars()
        app.workout.pick(try day("2026-08-21"))

        try store.startRun(of: "summit", on: today.day)
        app.refresh()

        let week = try week(of: app.workout)
        #expect(try content(of: app.workout).subheader == "Summit · Week 1 of 12 · Base")
        #expect(week.picked == today.day)
    }

    @Test func showTodayPutsTheTabBackOnToday() throws {
        let workout = try pillars().workout
        workout.pick(try day("2026-08-21"))

        workout.showToday()

        #expect(try week(of: workout).picked == today.day)
    }

    /// Before the run's first day the strip shows the days it dates, and today rests until the first session.
    @Test func beforeItsFirstDayTheTabRestsUntilTheFirstSession() throws {
        today.iso = "2026-08-02"
        let workout = try pillars().workout

        #expect(try content(of: workout).subheader == "Pillars")
        let week = try week(of: workout)
        #expect(week.strip.map(\.mark) == [.today, .planned, .planned, .none, .planned, .planned, .planned])
        #expect(
            week.card
                == .rest(
                    RestDayCard(
                        eyebrow: "Today · Sunday, Aug 2",
                        line: "Nothing planned",
                        next: RestDayCard.Next(label: "Tomorrow", name: "Lower Strength · Squat")
                    )))
    }
}
