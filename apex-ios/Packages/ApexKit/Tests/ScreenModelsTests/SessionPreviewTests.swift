import Core
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// A session's preview, opened from a session's row in a program's Weeks: the overview demo's Pillars on Thursday
/// 2026-08-20, against the real store in memory.
struct SessionPreviewTests {
    private let store: Store

    init() throws {
        store = try Store(.inMemory)
    }

    private struct NotLaidOut: Error {}

    /// The session laid out on `preview`.
    private func plan(of preview: SessionPreview) throws -> SessionPlan {
        guard case .loaded(let plan) = preview.plan else { throw NotLaidOut() }
        return plan
    }

    /// The preview a row of `content` opens, as whoever holds the screens is handed it.
    private func preview(of id: SessionLine.ID, in content: ProgramContentModel) -> SessionPreview? {
        var shown: SessionPreview?
        content.showSession = { shown = $0 }
        content.open(session: id)
        return shown
    }

    private func overviewContent(on iso: String = "2026-08-20", pausedOn: String? = nil) throws -> ProgramContentModel {
        let pauses = pausedOn.map { [($0, String?.none)] } ?? []
        return ProgramContentModel(
            program: try .sample("pillars"), storage: store, progress: try .pillars(on: iso, pauses: pauses))
    }

    @Test func aRowOfThisWeekOpensThatSessionOnItsDay() throws {
        let content = try overviewContent()
        let friday = try #require(content.thisWeek?[3])

        let preview = try #require(preview(of: friday.id, in: content))

        #expect(preview.title == "Fri, Aug 21")
        #expect(
            preview.card
                == SessionCard(
                    eyebrow: "Fri, Aug 21 · Week 3 · Hypertrophy", title: "Run + Hips", line: "5 exercises"))
        #expect(try plan(of: preview).sections.map(\.title) == ["Warm-up", "Exercises", "Post-workout"])
    }

    @Test func todaysSessionSaysToday() throws {
        let content = try overviewContent()
        let thursday = try #require(content.thisWeek?[2])

        let preview = try #require(preview(of: thursday.id, in: content))

        #expect(preview.title == "Thu, Aug 20")
        #expect(preview.card.eyebrow == "Today · Thu, Aug 20")
        #expect(preview.card.title == "Upper Strength · Heavy Pull")
        #expect(preview.card.line == "6 exercises")
    }

    /// A session of a later week is laid out as that week asks it: week 5 is a deload, in the same block.
    @Test func aRowOfALaterWeekOpensThatWeeksWork() throws {
        try store.setEstimatedMax(368, for: "back-squat")
        let content = try overviewContent()
        let monday = try #require(content.blocks.flatMap(\.weeks)[4].sessions.first)

        let preview = try #require(preview(of: monday.id, in: content))

        #expect(preview.title == "Mon, Aug 31")
        #expect(preview.card.eyebrow == "Mon, Aug 31 · Week 5 · Hypertrophy")
        guard case .rows(let rows) = try plan(of: preview).sections[1].groups[0] else {
            Issue.record("Monday's exercises do not open with plain rows")
            return
        }
        // 60% of 368 lb, to the nearest 5.
        #expect(rows[0] == PlanRow(name: "Back Squat", amount: "3 × 5 · 220 lb", note: "60% · RPE ≤ 8"))
        #expect(rows[1] == PlanRow(name: "Romanian Deadlift", amount: "3 × 8"))
    }

    /// While a run is paused a session past the pause has no day: its preview is named by its week.
    @Test func aSessionAPauseLeavesUndatedIsNamedByItsWeek() throws {
        let content = try overviewContent(pausedOn: "2026-08-20")
        let friday = try #require(content.thisWeek?[3])

        let preview = try #require(preview(of: friday.id, in: content))

        #expect(preview.title == "Week 3")
        #expect(preview.card.eyebrow == "Week 3 · Hypertrophy")
    }

    /// A program that is not running has no days: a row of week 6 opens week 6 of the program.
    @Test func withNoRunARowOpensItsWeekOfTheProgram() throws {
        let content = ProgramContentModel(program: try .sample("pillars"), storage: store)
        let thursday = try #require(content.blocks.flatMap(\.weeks)[5].sessions.first { $0.day == "Thu" })

        let preview = try #require(preview(of: thursday.id, in: content))

        #expect(thursday.id == SessionLine.ID(week: 6, index: 2))
        #expect(preview.title == "Week 6")
        #expect(
            preview.card
                == SessionCard(eyebrow: "Week 6 · Strength", title: "Upper Strength · Heavy Pull", line: "6 exercises"))
    }

    /// A program of one block names none, as Home's line does not.
    @Test func aOneBlockProgramNamesNoBlock() throws {
        let hypertrophy = try #require(Program.builtIn.first { $0.id == "pillars-hypertrophy" })
        let content = ProgramContentModel(program: hypertrophy, storage: store)

        let preview = try #require(preview(of: SessionLine.ID(week: 2, index: 0), in: content))

        #expect(preview.card.eyebrow == "Week 2")
        #expect(preview.card.title == "Athletic Power & Conditioning")
    }

    /// Review focus: a session that lists no exercises still opens, with no line and no lists.
    @Test func aSessionWithNoExercisesStillOpens() throws {
        let content = try overviewContent()
        let tuesday = try #require(content.thisWeek?[1])

        let preview = try #require(preview(of: tuesday.id, in: content))

        #expect(
            preview.card
                == SessionCard(
                    eyebrow: "Tue, Aug 18 · Week 3 · Hypertrophy", title: "Upper Strength · Heavy Push", line: nil))
        #expect(try plan(of: preview).sections.isEmpty)
    }

    @Test(arguments: [
        SessionLine.ID(week: 3, index: 9), SessionLine.ID(week: 12, index: 0), SessionLine.ID(week: 0, index: 0),
    ])
    func anIDThatIsNoSessionsOpensNothing(id: SessionLine.ID) throws {
        #expect(preview(of: id, in: try overviewContent()) == nil)
        #expect(preview(of: id, in: ProgramContentModel(program: try .sample("pillars"), storage: store)) == nil)
    }

    /// Review: a row must never be a dead tap. When the est. 1RMs could not be read the preview opens, with what
    /// needs no read (the day, the name, the count), and says the failure where the session would be laid out:
    /// never rows whose main lifts have lost their weights.
    @Test func aFailedReadOfTheMaxesIsSaidOnThePreview() throws {
        let storage = FailingStorage(store, failsReads: true)
        let content = ProgramContentModel(
            program: try .sample("pillars"), storage: storage, progress: try .pillars())

        let preview = try #require(preview(of: SessionLine.ID(week: 3, index: 2), in: content))

        #expect(preview.card.title == "Upper Strength · Heavy Pull")
        #expect(preview.card.line == "6 exercises")
        #expect(preview.plan == .failed(StorageFailure(reason: "Failed()")))
    }

    /// The preview is pushed over the screen whose row opened it, in Home's stack: the overview, and a program's
    /// preview.
    @Test func homePushesThePreviewOverTheScreenThatOpenedIt() throws {
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
        let today = try #require(Day(iso: "2026-08-20"))
        let home = HomeModel(programs: ProgramsModel(programs: Program.samples, storage: store) { today })

        home.openOverview()
        guard case .overview(let overview) = home.path.last else {
            Issue.record("The overview did not open: \(home.path)")
            return
        }
        overview.content.open(session: SessionLine.ID(week: 3, index: 2))

        guard case .session(let preview) = home.path.last else {
            Issue.record("The session's preview did not open: \(home.path)")
            return
        }
        #expect(home.path.count == 2)
        #expect(preview.card.title == "Upper Strength · Heavy Pull")

        home.path = [.programs]
        home.open(program: "summit")
        guard case .preview(let summit) = home.path.last else {
            Issue.record("Summit's preview did not open: \(home.path)")
            return
        }
        summit.content.open(session: SessionLine.ID(week: 1, index: 0))

        guard case .session(let first) = home.path.last else {
            Issue.record("The session's preview did not open over Summit: \(home.path)")
            return
        }
        #expect(home.path.count == 3)
        #expect(first.title == "Week 1")
        #expect(first.card.title == "Lower · Squat")
    }

    /// Review: a preview is over the overview of the run it is of. When the read no longer finds that run, the
    /// overview goes and the preview with it: Home says what the read found, and the ended run's summary stands in
    /// the overview's place.
    @Test func whenTheRunEndsThePreviewLeavesWithItsOverview() throws {
        let home = try homeWithAPreviewOpen()

        try store.endRun(on: try #require(Day(iso: "2026-08-20")))
        home.refresh()

        #expect(home.path.count == 1)
        if case .summary = home.path.first {} else { Issue.record("The summary is not in its place: \(home.path)") }
        #expect(home.program.map(\.endedLine) == .loaded("Pillars ended Aug 20"))
    }

    /// A preview is a value: the overview under it is shown the new day, and the preview still says the day it
    /// was opened for until it is opened again. A default, for Ben.
    @Test func aPreviewLeftOpenOvernightSaysTheDayItWasOpenedFor() throws {
        let today = Today("2026-08-20")
        let home = try homeWithAPreviewOpen(today)

        today.iso = "2026-08-21"
        home.refresh()

        guard home.path.count == 2, case .overview(let overview) = home.path[0],
            case .session(let preview) = home.path[1]
        else {
            Issue.record("The overview and the preview are not both on the path: \(home.path)")
            return
        }
        #expect(overview.content.thisWeek?.map(\.note) == [nil, nil, nil, "Today", nil])
        #expect(preview.card.eyebrow == "Today · Thu, Aug 20")
    }

    /// Home on the demo's run of Pillars, its overview open and Thursday's preview over it.
    private func homeWithAPreviewOpen(_ today: Today = Today("2026-08-20")) throws -> HomeModel {
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
        let home = HomeModel(programs: ProgramsModel(programs: Program.samples, storage: store) { today.day })
        home.openOverview()
        guard case .overview(let overview) = home.path.last else { throw NotLaidOut() }
        overview.content.open(session: SessionLine.ID(week: 3, index: 2))
        guard case .session = home.path.last else { throw NotLaidOut() }
        return home
    }
}
