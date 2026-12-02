import Core
import ScreenModels
import Store
import Testing
import Training

/// A day the run plans two sessions on: they share the Workout tab's day card and their lists follow each other.
/// No program has such a day; nothing may assume one session a day.
struct WorkoutTwoSessionsTests {
    private static let squat = Exercise(id: "squat", name: "Squat")
    private static let jog = Exercise(id: "jog", name: "Jog")

    private static let twice = Program(
        id: "twice",
        name: "Twice",
        goal: "Hybrid",
        level: "Advanced",
        line: "Lift, then run.",
        blocks: [Program.Block("Base", weeks: 1)],
        weekStart: .sunday,
        sessions: [
            Program.Session(
                "Lift",
                on: .monday,
                warmUp: [TrainingProtocol("Jump Rope", minutes: 3)],
                slots: [.single(.work(squat, [SetWork(sets: 3, .reps(5))]))]
            ),
            Program.Session(
                "Run",
                on: .monday,
                warmUp: [TrainingProtocol("Leg Swings", minutes: 2)],
                slots: [.single(.work(jog, [SetWork(sets: 1, .seconds(1200))]))]
            ),
        ]
    )

    @Test func twoSessionsOnOneDayShareTheCardAndTheirListsFollowEachOther() throws {
        let store = try Store(.inMemory)
        // A Monday.
        let today = try #require(Day(iso: "2026-08-03"))
        try store.startRun(of: "twice", on: today)
        let app = AppModel(home: HomeModel(programs: ProgramsModel(programs: [Self.twice], storage: store) { today }))

        guard case .loaded(let content) = app.workout.content, case .week(let week) = content.body else {
            Issue.record("The tab does not show a week: \(app.workout.content)")
            return
        }

        #expect(
            week.card
                == .session(
                    SessionCard(eyebrow: "Today · Monday, Aug 3", title: "Lift, Run", line: "2 exercises"), .start))
        #expect(week.plan?.sections.map(\.note) == ["5 min", nil])
        #expect(
            week.plan?.sections.map(\.groups) == [
                [.rows([PlanRow(name: "Jump Rope", amount: "3 min"), PlanRow(name: "Leg Swings", amount: "2 min")])],
                [.rows([PlanRow(name: "Squat", amount: "3 × 5"), PlanRow(name: "Jog", amount: "20 min")])],
            ])
    }

    /// Calendar's card for such a day is one card, as the tab's; its tap opens the first session's preview (a
    /// default: more than one session a day is not designed).
    @Test func calendarsCardForTwoSessionsOpensTheFirstsPreview() throws {
        let store = try Store(.inMemory)
        let today = try #require(Day(iso: "2026-08-03"))
        try store.startRun(of: "twice", on: today)
        let home = HomeModel(programs: ProgramsModel(programs: [Self.twice], storage: store) { today })
        home.openCalendar()
        guard case .calendar(let calendar) = try #require(home.path.last) else {
            Issue.record("This week did not open Calendar")
            return
        }
        let card = try #require(calendar.cards.first)
        #expect(calendar.cards.count == 1)
        #expect(card.title == "Lift, Run")

        calendar.open(card)

        guard case .session(let preview) = try #require(home.path.last) else {
            Issue.record("The card did not open a preview")
            return
        }
        #expect(preview.card.title == "Lift")
    }
}
