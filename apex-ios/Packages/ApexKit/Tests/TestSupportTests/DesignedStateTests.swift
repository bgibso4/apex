import Foundation
import ScreenModels
import TestSupport
import Testing

struct DesignedStateTests {
    /// `apex-ios/`, five folders up from this file.
    private static let iosRoot = (1...5).reduce(URL(filePath: #filePath)) { url, _ in url.deletingLastPathComponent() }

    @Test func everyDesignedStateHasAReferenceImage() {
        let withoutImage = DesignedState.allCases.map(\.rawValue).filter { name in
            !FileManager.default.fileExists(atPath: Self.iosRoot.appending(path: "design/mocks/\(name).png").path)
        }

        #expect(withoutImage == [], "add each to design/states.json and run make mocks")
    }

    @Test func everyScreenHasAPictureTestClass() {
        let screens = Set(DesignedState.allCases.map(\.screen)).sorted()
        let withoutClass = screens.filter { screen in
            let file = "SnapshotTests/\(screen.prefix(1).uppercased() + screen.dropFirst())PictureTests.swift"
            return !FileManager.default.fileExists(atPath: Self.iosRoot.appending(path: file).path)
        }

        #expect(
            withoutClass == [], "add SnapshotTests/<Screen>PictureTests.swift for each, and its rows in test-map.txt")
    }

    @Test func aStatesScreenIsTheNameBeforeTheDot() {
        #expect(DesignedState.homeNoProgram.screen == "home")
    }

    @Test func homeNoProgramIsTheMocksEndedState() {
        let model = DesignedState.homeNoProgram.appModel()

        #expect(model.selectedTab == .home)
        #expect(model.home.program.map(\.endedLine) == .loaded("Pillars ended Aug 20"))
    }

    @Test func homeWorkoutDayIsTheMocksThursday() {
        let model = DesignedState.homeWorkoutDay.appModel()

        #expect(model.selectedTab == .home)
        #expect(model.home.path.isEmpty)
        guard case .loaded(.active(let home)) = model.home.program, case .workout(let today) = home.today else {
            Issue.record("Home does not show a workout day: \(model.home.program)")
            return
        }
        #expect(home.subheader == "Pillars · Week 3 of 11 · Hypertrophy")
        #expect(today.eyebrow == "Today · Thursday, Aug 20")
        #expect(today.title == "Upper Strength · Heavy Pull")
    }

    /// The Home demo's check-in switch is on in all three of its states (`ckOn`): Tuesday's run, its Pain after not
    /// given, in the demo's words.
    @Test(arguments: [DesignedState.homeWorkoutDay, .homePaused, .homeNoProgram, .homeCheckIn])
    func everyHomeStateShowsTheMocksCheckIn(state: DesignedState) {
        let card = state.appModel().home.checkIn.card
        guard case .loaded(let card?) = card else {
            Issue.record("\(state.rawValue) shows no check-in: \(card)")
            return
        }
        #expect(card.context == "Tue’s run · 32 min · 3.4 mi")
        #expect(card.sheetEyebrow == "Check-in · Run 2 days ago")
        #expect(card.sheetContext == "Tue, Aug 18 · 32 min · 3.4 mi")
    }

    /// The demo's Rate tapped on its opening state: the sheet open on Tuesday's check-in, nothing picked.
    @Test func homeCheckInOpensTheSheet() {
        let checkIn = DesignedState.homeCheckIn.appModel().home.checkIn
        #expect(checkIn.asking?.context == "Tue’s run · 32 min · 3.4 mi")
        #expect(checkIn.pain == nil)
    }

    @Test func homePausedIsTheMocksPausedState() {
        let model = DesignedState.homePaused.appModel()

        guard case .loaded(.active(let home)) = model.home.program, case .paused(let today) = home.today else {
            Issue.record("Home does not show the paused card: \(model.home.program)")
            return
        }
        #expect(home.subheader == "Pillars · Week 3 of 11 · Paused")
        #expect(today.title == "Since Thu, Aug 20")
        #expect(today.line == "Next: Upper Strength · Heavy Pull")
        #expect(home.card.tag == "Paused · Week 3 of 11")
    }

    @Test func programsActiveIsTheMocksLibrary() throws {
        let model = DesignedState.programsActive.appModel()

        #expect(DesignedState.programsActive.screen == "programs")
        #expect(model.selectedTab == .home)
        #expect(model.home.path == [.programs])
        guard case .loaded(let sections) = model.home.programs.content else {
            Issue.record("The state's own store could not be read")
            return
        }
        #expect(sections.map(\.label) == ["Active", "All programs"])
        #expect(sections.first?.cards.map(\.name) == ["Pillars"])
        #expect(sections.first?.cards.first?.tag == "Week 3 of 11")
        #expect(sections.last?.cards.count == 5)
        // Home, under the pushed screen, shows the same program and week: both read it once, through Programs. Its
        // columns are filled by what is done, Programs' are the calendar's greys.
        guard case .loaded(.active(let home)) = model.home.program else {
            Issue.record("Home, under Programs, shows no active program: \(model.home.program)")
            return
        }
        #expect(home.card.id == sections.first?.cards.first?.id)
        #expect(home.card.tag == sections.first?.cards.first?.tag)
    }

    @Test func previewWeeksIsTheMocksSummit() {
        let model = DesignedState.previewWeeks.appModel()

        #expect(DesignedState.previewWeeks.screen == "preview")
        #expect(model.selectedTab == .home)
        #expect(model.home.path.first == .programs)
        guard model.home.path.count == 2, case .preview(let preview) = model.home.path.last else {
            Issue.record("Summit's preview is not on top of Programs: \(model.home.path)")
            return
        }
        #expect(preview.title == "Summit")
        #expect(preview.content.openWeeks == [1])
        #expect(preview.content.blocks.flatMap(\.weeks).count == 12)
        // The demo shows the preview with no program active.
        #expect(model.home.program == .loaded(.none))
    }

    /// Summit's preview, as the three Progression states open it. Nil when it is not on top of Programs.
    private func summitPreview(in state: DesignedState) -> ProgramPreviewModel? {
        let model = state.appModel()
        guard state.screen == "preview", model.home.path.count == 2, case .preview(let preview) = model.home.path.last
        else { return nil }
        return preview
    }

    @Test func previewProgressionIsTheMocksProgressionInPounds() throws {
        let preview = try #require(summitPreview(in: .previewProgression))

        #expect(preview.content.tab == .progression)
        #expect(preview.content.sheet == nil)
        guard case .loaded(let progression) = preview.content.progression else {
            Issue.record("The state's own store could not be read")
            return
        }
        #expect(progression.lifts.first?.line == "5×5 · 260 lb → 3×2 · 340 lb")
        #expect(progression.lifts.last?.line == "5×5 · 110 lb → 3×2 · 150 lb")
        #expect(progression.accessories?.title == "8 accessories")
    }

    @Test func previewLiftIsTheMocksBackSquatSheet() throws {
        let preview = try #require(summitPreview(in: .previewLift))

        guard case .lift(let plan) = preview.content.sheet else {
            Issue.record("No lift's sheet is open: \(String(describing: preview.content.sheet))")
            return
        }
        #expect(plan.title == "Back Squat")
        #expect(plan.line == "In Summit · from your est. 1RM 368 lb")
    }

    @Test func previewBlockIsTheMocksBasePlan() throws {
        let preview = try #require(summitPreview(in: .previewBlock))

        guard case .block(let plan) = preview.content.sheet else {
            Issue.record("No block's plan is open: \(String(describing: preview.content.sheet))")
            return
        }
        #expect(plan.title == "Base")
        #expect(plan.line == "Block 1 of 4")
    }

    /// Pillars' overview, as the overview's states open it: pushed from Home's card, in week 3 of 11. Nil when
    /// it is not the one screen over Home.
    private func pillarsOverview(in state: DesignedState) -> ProgramOverviewModel? {
        let model = state.appModel()
        guard state.screen == "overview", model.home.path.count == 1, case .overview(let overview) = model.home.path[0]
        else { return nil }
        return overview
    }

    @Test func overviewWeeksIsTheMocksPillarsInWeekThree() throws {
        let overview = try #require(pillarsOverview(in: .overviewWeeks))

        #expect(overview.title == "Pillars")
        #expect(overview.card.headline == "Week 3")
        #expect(overview.card.note == "of 11 · Hypertrophy")
        #expect(overview.content.tab == .weeks)
        #expect(overview.content.thisWeek?.map(\.day) == ["Mon 17", "Tue 18", "Thu 20", "Fri 21", "Sat 22"])
        #expect(overview.content.openWeeks.isEmpty)
        // The demo's done: "2 of 5 done", the weeks behind "5 of 5" (no check on a closed week: Ben, 2026-12-03), and "12 of 25 sessions".
        #expect(overview.content.thisWeekNote == "2 of 5 done")
        let weeks = overview.content.blocks.flatMap(\.weeks)
        #expect(weeks.prefix(2).map(\.note) == ["5 of 5", "5 of 5"])
        #expect(overview.content.blockRows.first?.line == "Week 3 of 5 · 12 of 25 sessions")
    }

    @Test func overviewProgressionIsTheMocksPlannedWeights() throws {
        let overview = try #require(pillarsOverview(in: .overviewProgression))

        #expect(overview.content.tab == .progression)
        #expect(overview.content.sheet == nil)
        guard case .loaded(let progression) = overview.content.progression else {
            Issue.record("The state's own store could not be read")
            return
        }
        #expect(
            progression.lifts.map(\.line) == [
                "This week 4×7 · 260 lb", "This week 4×7 · 190 lb", "This week 4×7 · 290 lb", "This week 4×7 · +30 lb",
            ])
        #expect(progression.accessories?.line == "This block 3×10–12 · step up when easy")
    }

    /// The same in kilograms, each a bar's 2.5 kg (units plan, U3): 70.5% of 368, 272, 413 and the pull-up's added
    /// 41 lb is 117.7, 87.0, 132.1 and 13.1 kg.
    @Test func overviewProgressionKilogramsIsThePlannedWeightsInKilograms() throws {
        let overview = try #require(pillarsOverview(in: .overviewProgressionKilograms))

        #expect(overview.content.tab == .progression)
        guard case .loaded(let progression) = overview.content.progression else {
            Issue.record("The state's own store could not be read")
            return
        }
        #expect(
            progression.lifts.map(\.line) == [
                "This week 4×7 · 117.5 kg", "This week 4×7 · 87.5 kg", "This week 4×7 · 132.5 kg",
                "This week 4×7 · +12.5 kg",
            ])
    }

    @Test func overviewLiftIsTheMocksBackSquatSheet() throws {
        let overview = try #require(pillarsOverview(in: .overviewLift))

        guard case .lift(let plan) = overview.content.sheet else {
            Issue.record("No lift's sheet is open: \(String(describing: overview.content.sheet))")
            return
        }
        #expect(plan.title == "Back Squat")
        #expect(plan.line == "Planned in Pillars · from your est. 1RM 368 lb")
    }

    /// The overview demo's Hypertrophy sheet: So far "12 / 25 · 7.6 · 3", "Week 3 of 5" at its right.
    @Test func overviewBlockIsTheMocksHypertrophySoFar() throws {
        let overview = try #require(pillarsOverview(in: .overviewBlock))

        guard case .block(let plan) = overview.content.sheet else {
            Issue.record("No block's plan is open: \(String(describing: overview.content.sheet))")
            return
        }
        #expect(plan.title == "Hypertrophy")
        #expect(plan.note == nil)
        #expect(plan.soFar?.note == "Week 3 of 5")
        #expect(plan.soFar?.stats.map(\.value) == ["12 / 25", "7.6", "3"])
    }

    /// The overview demo's Accessories sheet, over the block demo's logging: Barbell Row at 135, then 145 lb.
    @Test func overviewAccessoriesIsTheMocksSheet() throws {
        let overview = try #require(pillarsOverview(in: .overviewAccessories))

        guard case .accessories(let plan) = overview.content.sheet else {
            Issue.record("The Accessories sheet is not open: \(String(describing: overview.content.sheet))")
            return
        }
        #expect(plan.label == "This block")
        #expect(plan.note == "3×10–12 · RPE ≤ 8")
        let row = try #require(plan.rows.first { $0.id == "barbell-row" })
        #expect(row.line == "This week 4×8 · 145 lb")
        #expect(row.change == "+10 lb")
    }

    @Test func overviewPausedIsTheMocksPausedPillars() throws {
        let overview = try #require(pillarsOverview(in: .overviewPaused))

        #expect(overview.pausedCard?.title == "Since Thu, Aug 20")
        #expect(overview.pausedCard?.line == "Next: Upper Strength · Heavy Pull")
        #expect(overview.card.headline == "Week 3")
        #expect(overview.card.stats.last == Stat(value: "—", label: "Ends"))
        #expect(overview.content.tab == .weeks)
        #expect(overview.content.thisWeek?.map(\.day) == ["Mon 17", "Tue 18", "—", "—", "—"])
        #expect(overview.content.thisWeekNote == "Dated when you resume")
    }

    @Test func overviewScheduleIsTheMocksSheetOnTheDayTheWeekOpensOn() throws {
        let overview = try #require(pillarsOverview(in: .overviewSchedule))
        let sheet = try #require(overview.schedule)

        #expect(sheet.pills.filter(\.isChosen).map(\.letter) == ["M"])
        #expect(sheet.rows.map(\.day) == ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"])
        #expect(sheet.rows.filter(\.isRest).map(\.day) == ["Wed", "Sun"])
        #expect(sheet.note == "Your week starts on Monday now.")
        #expect(overview.content.tab == .weeks)
    }

    @Test func anUnknownNameIsAnsweredWithEveryKnownOne() {
        let message = DesignedState.unknownMessage(for: "home.nope")

        #expect(message.contains("home.nope"))
        #expect(DesignedState.allCases.allSatisfy { message.contains($0.rawValue) })
    }

    /// ••• Archive is tapped once Exercise detail is shown, never while the page is first built: asked for then, the
    /// system's dialog was at times never presented.
    @MainActor @Test func theArchiveQuestionIsAskedOnlyOnceTheScreenIsShown() throws {
        let app = DesignedState.exerciseArchiveAsk.appModel()
        guard case .exercise(let detail, nil)? = app.progress.path.last else {
            Issue.record("Exercise detail is not open")
            return
        }
        #expect(!detail.isAskingToArchive)

        #expect(DesignedState.exerciseArchiveAsk.openSystemDialog(in: app))
        #expect(detail.isAskingToArchive)
    }

    @MainActor @Test(arguments: [DesignedState.exerciseMain, .exercisesArchived, .homeWorkoutDay])
    func aStateWithNoDialogOpensNone(_ state: DesignedState) {
        #expect(!state.openSystemDialog(in: state.appModel()))
    }
}
