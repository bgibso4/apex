import XCTest

/// The live workout: a program started, today's session started from the Workout tab, a warm-up protocol ticked,
/// the app killed and found again on the workout with the tick kept; and, on its own from the live demo, Finish
/// workout through the menu and the skip sheet (a reason picked in a row's menu) onto Workout complete, whose Skipped
/// says it, Done, and the tab at rest with today done. The two were one journey until it took 21.1 s on a calm Mac
/// (2026-12-03): two launches and a kill are most of a journey's time. Nothing depends on the weekday: a program
/// started today has a session today (its first), the live demo is drawn on the mocks' fixed day and clock, and
/// every control is found by its identifier.
@MainActor
final class LiveWorkoutJourneyTests: XCTestCase {
    /// The pinned button's room over the tab bar: 16 pt in `pinnedFoot`, with some slack for the bar's own edge.
    private static let footRoom: CGFloat = 40

    override func setUp() {
        continueAfterFailure = false
    }

    func testAWorkoutIsStartedAndSurvivesAKill() {
        // Pillars Hypertrophy, running from today (`-Running`): today's session is its first.
        var app = launchApp(["-FreshData", "-Maxes", "-Running", "pillars-hypertrophy"])
        XCTAssertTrue(app.staticTexts["Week 1 of 6"].appears(within: 10), failure(in: app, "The program did not start"))

        app.tabBars.buttons["Workout"].tap()
        app.buttons["Start Workout"].tap()
        let end = app.buttons["live.end"]
        XCTAssertTrue(end.appears(within: 5), failure(in: app, "The workout did not start"))
        // Continue is pinned above the tab bar (Ben, 2026-12-01): in the content, under the warm-up's three rows, it
        // sat mid-screen. The pictures show the content scrolling under it.
        let tabBar = app.tabBars.firstMatch.frame
        let pinned = end.frame
        XCTAssertTrue(
            pinned.maxY <= tabBar.minY && tabBar.minY - pinned.maxY < Self.footRoom,
            failure(in: app, "Continue is not pinned above the tab bar: \(pinned) over \(tabBar)"))
        let tick = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'live.protocol.'")).firstMatch
        let name = tick.identifier
        tick.tap()
        XCTAssertTrue(
            app.buttons[name].satisfies("value == 'ticked'", within: 5),
            failure(in: app, "The protocol was not ticked"))

        // Killed and launched again, with no flag: the app opens on the workout, as it was.
        app.terminate()
        app = launchApp()
        XCTAssertTrue(app.buttons["live.end"].appears(within: 10), failure(in: app, "The workout was not found again"))
        XCTAssertEqual(app.buttons[name].value as? String, "ticked", "The tick was lost")
    }

    /// Finish workout with sets left: the skip sheet, a reason picked in a row's menu, Workout complete saying it
    /// under Skipped, then Done and the tab at rest with today done. On the live demo: its workout under way.
    func testAWorkoutIsFinishedThroughTheSkipSheet() {
        let app = launchApp(["-State", "live.exercises"])
        XCTAssertTrue(app.buttons["live.end"].appears(within: 10), failure(in: app, "The workout did not open"))
        app.buttons["More"].tap()
        app.buttons["Finish workout"].tap()
        let finish = app.buttons["skip.finish"]
        XCTAssertTrue(finish.appears(within: 5), failure(in: app, "Finish workout did not open the skip sheet"))
        app.buttons["Add reason"].firstMatch.tap()
        let reason = app.buttons["Machine busy"]
        XCTAssertTrue(reason.appears(within: 5), failure(in: app, "The reasons' menu did not open"))
        reason.tap()
        XCTAssertTrue(
            app.buttons["Machine busy"].appears(within: 5), failure(in: app, "The pill does not say the reason"))
        finish.tap()
        let complete = app.buttons["Done"]
        XCTAssertTrue(complete.appears(within: 5), failure(in: app, "Finish did not land on Workout complete"))
        XCTAssertTrue(
            app.staticTexts["Machine busy"].exists, failure(in: app, "Workout complete's Skipped lost the reason"))
        complete.tap()
        let done = app.staticTexts.matching(NSPredicate(format: "label ENDSWITH '· Done'")).firstMatch
        XCTAssertTrue(done.appears(within: 5), failure(in: app, "The tab does not say today is done"))
    }

    /// Ben's recording from the phone (2026-12-01): the set editor on 123, ✓ kept the numbers and closed the sheet,
    /// and the sheet came straight back on the same set, again and again. The typed field, ending its editing as
    /// the sheet left, wrote the editor back after ✓ had closed it. On the live demo: Barbell Row's set 1, 165 lb.
    func testTheEditorClosedByItsCheckStaysClosed() {
        let app = launchApp(["-State", "live.exercises"])
        let numbers = app.buttons["live.numbers.barbell-row.1"]
        XCTAssertTrue(numbers.appears(within: 10), failure(in: app, "The workout did not open"))
        numbers.tap()
        let check = app.buttons["sheet.done"]
        XCTAssertTrue(check.appears(within: 5), failure(in: app, "The set editor did not open"))
        app.buttons["123"].tap()
        app.typeText("0")
        check.tap()

        XCTAssertTrue(check.disappears(within: 5), failure(in: app, "✓ did not close the editor"))
        XCTAssertFalse(check.appears(within: 2), failure(in: app, "The editor opened again by itself"))
    }

    /// Ben on the phone (2026-12-03): "When I go to add a note on an exercise during the workout, it is just
    /// continuously popping up after I click done." The editor's bug above, on the Note sheet: its field, ending its
    /// editing as the sheet left, wrote the note back after ✓ had closed it. On the live demo: Barbell Row's Note.
    func testTheNoteClosedByItsCheckStaysClosed() {
        let app = launchApp(["-State", "live.exercises"])
        let note = app.buttons["live.note.barbell-row"]
        XCTAssertTrue(note.appears(within: 10), failure(in: app, "The workout did not open"))
        // Near the pill's end, which missed a tap while its capsule was drawn from outside it (issue 378).
        note.tap(near: .trailing)
        let field = app.descendants(matching: .any)["live.note.field"]
        XCTAssertTrue(field.appears(within: 5), failure(in: app, "The Note sheet did not open"))
        app.typeText("Grip")
        // Ben's "Done" is the sheet's ✓ (its name is Done), tapped as he typed, with the keyboard up. The keyboard
        // bar has a Done of its own, which only puts the keyboard away and leaves the sheet open: the ✓ is found by
        // its identifier, never by that word.
        XCTAssertTrue(app.keyboards.firstMatch.exists, failure(in: app, "The keyboard was not up as he typed"))
        app.buttons["sheet.done"].tap()

        XCTAssertTrue(field.disappears(within: 5), failure(in: app, "✓ did not close the Note sheet"))
        XCTAssertFalse(field.appears(within: 2), failure(in: app, "The Note sheet opened again by itself"))
    }

    /// Ben on the phone (2026-12-01): "when I start a timed exercise ... it shifts everything down slightly". The
    /// clock that shows at the card's right as a set runs takes the room it always had: nothing under it moves. On
    /// the live demo's Timed sets: Suitcase Carry open on its first set.
    func testStartingATimedSetMovesNothing() {
        let app = launchApp(["-State", "live.timed"])
        let start = app.buttons["live.set.suitcase-carry.1"]
        XCTAssertTrue(start.appears(within: 10), failure(in: app, "The timed card did not open"))
        // Measured from the card's top, so the page scrolling to the card is not counted.
        let card = app.descendants(matching: .any)["live.exercise.suitcase-carry"]
        let name = app.buttons["live.name.suitcase-carry"]
        let next = app.buttons["live.set.suitcase-carry.2"]
        let before = [name.frame.minY - card.frame.minY, next.frame.minY - card.frame.minY]

        start.tap()

        XCTAssertTrue(start.satisfies("value == 'running'", within: 5), failure(in: app, "▶ did not start the set"))
        let after = [name.frame.minY - card.frame.minY, next.frame.minY - card.frame.minY]
        XCTAssertEqual(after[0], before[0], accuracy: 0.5, "The card's name moved as the clock showed")
        XCTAssertEqual(after[1], before[1], accuracy: 0.5, "The card's rows moved as the clock showed")
    }

    /// The RPE row is the system's slider (Ben, 2026-12-02: the lab's "liquid glass" one): moved to 9 and let go,
    /// the rating is written and the card closes after the demo's beat, its tally saying it. On the live demo's
    /// Effort slider: Barbell Row, every set logged, rated 8 and still open.
    func testTheRPESliderRatesAndClosesTheCard() {
        let app = launchApp(["-State", "live.rpe"])
        let slider = app.sliders.firstMatch
        XCTAssertTrue(slider.appears(within: 10), failure(in: app, "The RPE row has no slider"))

        slider.adjust(toNormalizedSliderPosition: 0.75)

        XCTAssertTrue(slider.disappears(within: 5), failure(in: app, "Letting go did not close the card"))
        let tally = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'RPE 9'")).firstMatch
        XCTAssertTrue(tally.appears(within: 5), failure(in: app, "The closed card does not say RPE 9"))
    }

    /// Swap's Add reason pill and its ✕ take their touches with the keys down and up (issue 357 found a row's tap
    /// swallowing a button's touch in Add link). On the live demo's Swap sheet over Barbell Row (`live.swap`): Machine
    /// busy picked with the keys down, changed to It hurts with them up, a search hiding Suggested, ✕ with them up;
    /// Swap again opens on Suggested with no reason, ✕ having kept neither. Its Suggested rows are the next test: the two were one journey until its steps took 10.7 to 13.5 s against 12
    /// (issue 302, 2026-12-08).
    func testSwapsReasonPillAndCloseTakeTheirTouchesWithTheKeysUpOrDown() {
        let app = launchApp(["-State", "live.swap"])
        let search = app.textFields["picker.search"]
        XCTAssertTrue(search.appears(within: 10), failure(in: app, "The Swap sheet did not open"))
        pickReason("Machine busy", from: "Add reason", in: app)
        let chinUp = app.buttons["picker.suggested.chin-up"]
        XCTAssertTrue(chinUp.appears(within: 5), failure(in: app, "Suggested does not list Chin-up"))

        search.tap()
        let keyboard = app.keyboards.firstMatch
        XCTAssertTrue(keyboard.appears(within: 5), failure(in: app, "The search did not bring up its keys"))
        pickReason("It hurts", from: "Machine busy", in: app)
        XCTAssertTrue(keyboard.exists, failure(in: app, "The keys went down as the pill was used"))
        search.typeText("Hammer Row")
        XCTAssertTrue(
            app.buttons["picker.row.hammer-row"].appears(within: 5), failure(in: app, "The search did not find it"))
        XCTAssertFalse(chinUp.exists, failure(in: app, "Suggested still shows while he types"))
        app.buttons["Close"].tap()
        XCTAssertTrue(search.disappears(within: 5), failure(in: app, "✕ did not close the sheet with the keys up"))

        // ✕ keeps nothing: Swap again opens on Suggested, its pill asking for a reason.
        app.buttons["live.swap.barbell-row"].tap()
        XCTAssertTrue(
            app.buttons["picker.suggested.bent-over-row-smith-machine"].appears(within: 5),
            failure(in: app, "Swap did not open on Suggested again"))
        XCTAssertTrue(app.buttons["Add reason"].exists, failure(in: app, "The reason was kept through ✕"))
    }

    /// Swap's Suggested rows take their touches with the keys down and up, and the reason goes with the swap onto the
    /// card. On the live demo's Swap sheet over Barbell Row (`live.swap`): Bent-Over Row (Smith Machine)'s Suggested
    /// row tapped with the keys down, then Undo swap; Swap again, Machine busy picked with the keys up and Chin-up's
    /// Suggested row, which only Machine busy brings in, tapped with them up.
    func testSwapsSuggestedRowsTakeTheirTouchesWithTheKeysUpOrDown() {
        let app = launchApp(["-State", "live.swap"])
        let search = app.textFields["picker.search"]
        XCTAssertTrue(search.appears(within: 10), failure(in: app, "The Swap sheet did not open"))

        // A Suggested row with the keys down: no reason, so the card says only what it stands in for.
        let smithRow = app.buttons["picker.suggested.bent-over-row-smith-machine"]
        XCTAssertTrue(smithRow.appears(within: 5), failure(in: app, "Swap did not open on Suggested"))
        smithRow.tap()
        XCTAssertTrue(search.disappears(within: 5), failure(in: app, "The Suggested row did not swap"))
        XCTAssertTrue(
            app.staticTexts["for Barbell Row"].appears(within: 5), failure(in: app, "The card does not say for what"))
        app.buttons["live.swap.bent-over-row-smith-machine"].tap()

        // This time the reason that reaches the card is picked, and the Suggested row tapped, with the keys up.
        let swap = app.buttons["live.swap.barbell-row"]
        XCTAssertTrue(swap.appears(within: 5), failure(in: app, "Undo swap did not bring Barbell Row back"))
        swap.tap()
        XCTAssertTrue(search.appears(within: 5), failure(in: app, "Swap did not open its sheet again"))
        search.tap()
        let keyboard = app.keyboards.firstMatch
        XCTAssertTrue(keyboard.appears(within: 5), failure(in: app, "The search did not bring up its keys"))
        pickReason("Machine busy", from: "Add reason", in: app)
        let chinUp = app.buttons["picker.suggested.chin-up"]
        XCTAssertTrue(chinUp.appears(within: 5), failure(in: app, "Suggested does not list it for Machine busy"))
        XCTAssertTrue(keyboard.exists, failure(in: app, "The keys were not up as the row was tapped"))
        chinUp.tap()
        XCTAssertTrue(search.disappears(within: 5), failure(in: app, "The row did not swap with the keys up"))
        XCTAssertTrue(
            app.staticTexts["for Barbell Row · Machine busy"].appears(within: 5),
            failure(in: app, "The card does not say what it stands in for and why"))
    }

    /// The pill that says `shown` opens the reasons' menu, and `reason` picked there shows in it.
    private func pickReason(_ reason: String, from shown: String, in app: XCUIApplication) {
        app.buttons[shown].tap()
        let item = app.buttons[reason]
        XCTAssertTrue(item.appears(within: 5), failure(in: app, "The pill saying \(shown) did not open its menu"))
        item.tap()
        // The menu gone, its items with it, and the pill no longer saying what it said: then it says the reason.
        XCTAssertTrue(app.buttons[shown].disappears(within: 5), failure(in: app, "The pill still says \(shown)"))
        XCTAssertTrue(app.buttons[reason].exists, failure(in: app, "The pill does not say \(reason)"))
    }

    /// The review of #193: the rest after a superset's round showed in place of its round, larger, and the members
    /// moved down. Its room is always laid out beside the round, as the live demo draws it. On the live demo's
    /// superset: Plyo Push-up's set 1, then Copenhagen Plank's, which ends the round and starts its rest.
    func testASupersetsRestMovesNothing() {
        let app = launchApp(["-State", "live.exercises"])
        let superset = app.descendants(matching: .any)["live.superset"]
        let plyo = app.descendants(matching: .any)["live.exercise.plyo-push-up"]
        XCTAssertTrue(plyo.appears(within: 10), failure(in: app, "The workout did not open"))
        plyo.tap()
        app.buttons["live.set.plyo-push-up.1"].tap()
        let plank = app.buttons["live.set.copenhagen-plank.1"]
        XCTAssertTrue(plank.appears(within: 5), failure(in: app, "Copenhagen Plank did not open"))
        let before = plyo.frame.minY - superset.frame.minY

        // ▶ then ■: the round's last set, logged.
        plank.tap()
        XCTAssertTrue(plank.satisfies("value == 'running'", within: 5), failure(in: app, "▶ did not start the set"))
        plank.tap()

        XCTAssertTrue(
            app.buttons["live.set.plyo-push-up.2"].appears(within: 5),
            failure(in: app, "The round did not end on Plyo Push-up"))
        XCTAssertTrue(
            app.buttons["live.superset.rest"].isEnabled, failure(in: app, "The round's rest did not show"))
        XCTAssertEqual(
            plyo.frame.minY - superset.frame.minY, before, accuracy: 0.5, "The members moved as the rest showed")
    }
}
