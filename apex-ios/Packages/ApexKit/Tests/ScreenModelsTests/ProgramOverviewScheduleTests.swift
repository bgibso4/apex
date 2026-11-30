import Core
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Change schedule on the overview, against the real store in memory, with the overview where the app has it: on
/// Home's path. Home reads the run again after Save and hands it to the overview, so these go through Home. The
/// run is the overview demo's: Pillars from Monday 2026-08-03, in week 3 on Thursday the 20th.
struct ProgramOverviewScheduleTests {
    private let store: Store
    private let clock = Today("2026-08-20")
    /// Every Home a test opened, kept for as long as the test runs: an overview reaches its Home through a weak
    /// reference, as it does in the app, where the app holds Home.
    private let homes = Kept()

    init() throws {
        store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
    }

    /// The mock's sheet: the day the run's weeks open on picked, the week as it is, and nothing written.
    @Test func theSheetOpensOnTheDayTheWeekOpensOn() throws {
        let (_, overview) = try opened()
        #expect(overview.schedule == nil)

        overview.changeSchedule()

        let sheet = try #require(overview.schedule)
        #expect(sheet.title == "Change schedule")
        #expect(sheet.line == "Pick the day your week starts")
        #expect(sheet.pillsLabel == "Week starts on")
        #expect(sheet.weekLabel == "Your week")
        #expect(sheet.saveLabel == "Save")
        #expect(sheet.chosen == .monday)
        // In the order of the program's week, which opens on Sunday.
        #expect(sheet.pills.map(\.letter) == ["S", "M", "T", "W", "T", "F", "S"])
        #expect(sheet.pills.map(\.name).first == "Sunday")
        #expect(sheet.pills.filter(\.isChosen).map(\.weekday) == [.monday])
        #expect(sheet.rows.map(\.day) == ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"])
        #expect(
            sheet.rows.map(\.name) == [
                "Lower Strength · Squat", "Upper Strength · Heavy Push", "Rest", "Upper Strength · Heavy Pull",
                "Run + Hips", "Full Body · Volume", "Rest",
            ])
        #expect(sheet.rows.map(\.isRest) == [false, false, true, false, false, false, true])
        #expect(sheet.note == "Your week starts on Monday now.")
        #expect(try store.currentRun()?.weekStarts == [])
    }

    /// Picking a day changes Your week at once, every session in its place, and writes nothing.
    @Test func pickingADayShowsTheWeekItMakes() throws {
        let (_, overview) = try opened()
        overview.changeSchedule()
        let sheet = try #require(overview.schedule)

        sheet.choose(.wednesday)

        #expect(sheet.pills.filter(\.isChosen).map(\.weekday) == [.wednesday])
        #expect(sheet.rows.map(\.day) == ["Wed", "Thu", "Fri", "Sat", "Sun", "Mon", "Tue"])
        #expect(
            sheet.rows.map(\.name) == [
                "Lower Strength · Squat", "Upper Strength · Heavy Push", "Rest", "Upper Strength · Heavy Pull",
                "Run + Hips", "Full Body · Volume", "Rest",
            ])
        #expect(sheet.note == "Starts next week, Wed Aug 26. This week stays as it is.")
        #expect(try store.currentRun()?.weekStarts == [])
        #expect(overview.card.stats.last == Stat(value: "Oct 18", label: "Ends"))
    }

    /// The demo's line for every day of the week.
    @Test(arguments: [
        (Weekday.tuesday, "Starts next week, Tue Aug 25. This week stays as it is."),
        (.thursday, "Starts next week, Thu Aug 27. This week stays as it is."),
        (.friday, "Starts next week, Fri Aug 28. This week stays as it is."),
        (.saturday, "Starts next week, Sat Aug 29. This week stays as it is."),
        (.sunday, "Starts next week, Sun Aug 30. This week stays as it is."),
        (.monday, "Your week starts on Monday now."),
    ])
    func theLineSaysWhenTheDayPickedStarts(weekday: Weekday, line: String) throws {
        let (_, overview) = try opened()
        overview.changeSchedule()

        overview.schedule?.choose(weekday)

        #expect(overview.schedule?.note == line)
    }

    /// Review focus: Save records the choice on the day of the tap, closes the sheet, and the overview shows what
    /// the sheet said: this week as it was, the next from Wednesday the 26th, the run two days longer.
    @Test func savingRecordsTheChoiceAndTheOverviewShowsIt() throws {
        let (home, overview) = try opened()
        overview.changeSchedule()
        let sheet = try #require(overview.schedule)
        sheet.choose(.wednesday)

        clock.iso = "2026-08-21"
        sheet.save()

        #expect(
            try store.currentRun()?.weekStarts
                == [ProgramWeekStart(weekday: .wednesday, chosenOn: try day("2026-08-21"))])
        #expect(overview.schedule == nil)
        #expect(overview.scheduleSaves == 1)
        #expect(sheet.failure == nil)
        #expect(home.path == [.overview(overview)])
        #expect(overview.card.headline == "Week 3")
        #expect(overview.card.stats.last == Stat(value: "Oct 20", label: "Ends"))
        #expect(overview.content.thisWeek?.map(\.day) == ["Mon 17", "Tue 18", "Thu 20", "Fri 21", "Sat 22"])
        let weeks = overview.content.blocks.flatMap(\.weeks)
        #expect(weeks[3].note == "Aug 26")
        #expect(weeks[3].sessions.map(\.day) == ["Wed 26", "Thu 27", "Sat 29", "Sun 30", "Mon 31"])
        #expect(weeks[4].note == "Sep 2")
    }

    /// The top card's tiles are the week as last chosen, from the day chosen.
    @Test func afterSaveTheTilesAreTheWeekChosen() throws {
        let (_, overview) = try opened()
        #expect(overview.card.days.map(\.letter) == ["S", "M", "T", "W", "T", "F", "S"])
        overview.changeSchedule()
        overview.schedule?.choose(.wednesday)

        overview.schedule?.save()

        #expect(overview.card.days.map(\.letter) == ["W", "T", "F", "S", "S", "M", "T"])
        #expect(overview.card.days.map(\.isTrainingDay) == [true, true, false, true, true, true, false])
    }

    /// Save with the day the weeks already open on: nothing to record, and the sheet closes.
    @Test func savingTheDayItAlreadyOpensOnWritesNothing() throws {
        let storage = FailingStorage(store, failsWrites: true)
        let (_, overview) = try opened(storage)
        overview.changeSchedule()
        let sheet = try #require(overview.schedule)
        sheet.choose(.wednesday)
        sheet.choose(.monday)

        sheet.save()

        #expect(sheet.failure == nil)
        #expect(overview.schedule == nil)
        #expect(overview.scheduleSaves == 1)
        #expect(try store.currentRun()?.weekStarts == [])
    }

    /// A choice that cannot be written is said over the sheet, which stays, and nothing else changes.
    @Test func aChoiceThatCannotBeWrittenIsSaidAndTheSheetStays() throws {
        let storage = FailingStorage(store, failsWrites: true)
        let (home, overview) = try opened(storage)
        overview.changeSchedule()
        let sheet = try #require(overview.schedule)
        sheet.choose(.wednesday)

        sheet.save()

        #expect(sheet.failure == StorageFailure(reason: "Failed()"))
        #expect(sheet.failureTitle == "Could not reschedule Pillars")
        #expect(overview.schedule === sheet)
        #expect(overview.scheduleSaves == 0)
        #expect(sheet.chosen == .wednesday)
        #expect(try store.currentRun()?.weekStarts == [])
        #expect(overview.card.stats.last == Stat(value: "Oct 18", label: "Ends"))
        #expect(home.path == [.overview(overview)])

        // Said, and tried again once the store works: it goes through.
        sheet.failure = nil
        storage.failsWrites = false
        sheet.save()
        #expect(overview.schedule == nil)
        #expect(try store.currentRun()?.weekStarts.map(\.weekday) == [.wednesday])
    }

    /// Opened again before the choice is in effect, the sheet has that day picked and says when it starts. The
    /// old day picked again puts the week back.
    @Test func aChoiceNotYetInEffectCanBeChangedAndPutBack() throws {
        let (_, overview) = try opened()
        overview.changeSchedule()
        overview.schedule?.choose(.wednesday)
        overview.schedule?.save()

        clock.iso = "2026-08-21"
        overview.changeSchedule()
        let sheet = try #require(overview.schedule)
        #expect(sheet.chosen == .wednesday)
        #expect(sheet.rows.map(\.day).first == "Wed")
        #expect(sheet.note == "Starts next week, Wed Aug 26. This week stays as it is.")

        sheet.choose(.tuesday)
        #expect(sheet.note == "Starts next week, Tue Aug 25. This week stays as it is.")
        // The week the run is in opens on Monday, but Save has a choice to change: the line says what it does.
        sheet.choose(.monday)
        #expect(sheet.note == "Starts next week, Mon Aug 24. This week stays as it is.")
        sheet.save()

        #expect(overview.card.stats.last == Stat(value: "Oct 18", label: "Ends"))
        #expect(overview.content.blocks.flatMap(\.weeks)[3].note == "Aug 24")
        #expect(overview.scheduleSaves == 2)
    }

    /// Review: what the sheet says is what Save does. Chosen again inside the days a first choice added: the old
    /// day, on Monday the 24th, when the week would have opened that very day. It opens a week later.
    @Test func chosenAgainInsideTheDaysAddedTheLineIsWhatSaveDoes() throws {
        try store.chooseWeekStart(.wednesday, on: try day("2026-08-20"))
        clock.iso = "2026-08-24"
        let (_, overview) = try opened()
        overview.changeSchedule()
        let sheet = try #require(overview.schedule)

        sheet.choose(.monday)
        #expect(sheet.note == "Starts next week, Mon Aug 31. This week stays as it is.")
        sheet.save()

        #expect(overview.card.headline == "Week 3")
        #expect(overview.content.blocks.flatMap(\.weeks)[3].note == "Aug 31")
    }

    /// Review: and chosen on the day of a resume, when the run is in the week it came back to (paused on Sunday
    /// the 23rd with week 3 behind him, back on Monday the 31st): that week stays, and the next opens on the day.
    @Test func chosenOnTheDayOfAResumeTheLineIsWhatSaveDoes() throws {
        try store.pauseRun(on: try day("2026-08-23"))
        try store.resumeRun(on: try day("2026-08-31"))
        clock.iso = "2026-08-31"
        let (_, overview) = try opened()
        overview.changeSchedule()
        let sheet = try #require(overview.schedule)

        sheet.choose(.wednesday)
        #expect(sheet.note == "Starts next week, Wed Sep 9. This week stays as it is.")
        sheet.save()

        #expect(overview.card.headline == "Week 4")
        #expect(overview.content.thisWeek?.map(\.day).first == "Mon 31")
        #expect(overview.content.blocks.flatMap(\.weeks)[4].note == "Sep 9")
    }

    /// While the run is paused the next week has no day, and the line gives none. Saved, the choice is there for
    /// the resume.
    @Test func whilePausedTheLineHasNoDate() throws {
        let (_, overview) = try opened()
        overview.askToPause()
        overview.confirmPause()
        overview.changeSchedule()
        let sheet = try #require(overview.schedule)
        #expect(sheet.note == "Your week starts on Monday now.")

        sheet.choose(.wednesday)
        #expect(sheet.note == "Starts next week. This week stays as it is.")
        #expect(sheet.rows.map(\.day).first == "Wed")
        sheet.save()

        #expect(overview.isPaused)
        #expect(overview.card.stats.last == Stat(value: "—", label: "Ends"))
        #expect(overview.content.blocks.flatMap(\.weeks)[3].note == "—")

        clock.iso = "2026-08-25"
        overview.resume()
        #expect(overview.content.blocks.flatMap(\.weeks)[3].note == "Sep 2")
    }

    /// A choice starts next week: with no week after the one the run is in, the menu does not offer it.
    @Test(arguments: [
        ("2026-08-02", false), ("2026-08-03", true), ("2026-10-11", true), ("2026-10-12", false),
        ("2026-10-19", false),
    ])
    func theMenuOffersItWhileAWeekFollowsTheOneTheRunIsIn(today: String, offered: Bool) throws {
        clock.iso = today
        let (_, overview) = try opened()

        #expect(overview.canChangeSchedule == offered)
        overview.changeSchedule()
        #expect((overview.schedule != nil) == offered)
    }

    /// The day changes under an open sheet: it is shown the run on the day it is now.
    @Test func anOpenSheetFollowsTheDay() throws {
        let (home, overview) = try opened()
        overview.changeSchedule()
        let sheet = try #require(overview.schedule)
        sheet.choose(.wednesday)

        clock.iso = "2026-08-27"
        home.refresh()

        #expect(overview.schedule === sheet)
        #expect(sheet.chosen == .wednesday)
        #expect(sheet.note == "Starts next week, Wed Sep 2. This week stays as it is.")
    }

    /// Review: a sheet left open until the run's last week has nothing to offer, and closes.
    @Test func anOpenSheetClosesWhenNoWeekFollows() throws {
        let (home, overview) = try opened()
        overview.changeSchedule()
        #expect(overview.schedule != nil)

        clock.iso = "2026-10-12"
        home.refresh()

        #expect(overview.schedule == nil)
        #expect(overview.scheduleSaves == 0)
        #expect(try store.currentRun()?.weekStarts == [])
    }

    /// Home, with the overview of the active program open on its path. `storage` stands in for the store when a
    /// write must fail.
    private func opened(_ storage: (any ProgramsStorage)? = nil) throws -> (HomeModel, ProgramOverviewModel) {
        let clock = clock
        let home = HomeModel(
            programs: ProgramsModel(programs: Program.samples, storage: storage ?? store) { clock.day })
        homes.all.append(home)
        home.openOverview()
        guard case .overview(let overview) = home.path.last else { throw NotOpened() }
        return (home, overview)
    }

    private struct NotOpened: Error {}

    private final class Kept {
        var all: [HomeModel] = []
    }

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }
}
