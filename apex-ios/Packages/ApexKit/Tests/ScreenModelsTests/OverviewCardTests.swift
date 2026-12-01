import ScreenModels
import TestSupport
import Testing
import Training

/// The overview's top card: the overview demo's Pillars, eleven weeks from Monday 2026-08-03
/// (`design/export/app/program.dc.html`).
struct OverviewCardTests {
    @Test func inARunItSaysTheWeekAndItsBlock() throws {
        let card = OverviewCard(try .pillars())

        #expect(card.headline == "Week 3")
        #expect(card.note == "of 11 · Hypertrophy")
        #expect(card.stats == [Stat(value: "Aug 3", label: "Started"), Stat(value: "Oct 18", label: "Ends")])
    }

    @Test func theBarsShowHowFarTheRunIs() throws {
        let card = OverviewCard(try .pillars())

        #expect(card.bars.map(\.names) == [["Hypertrophy", "Hyp"], ["Strength", "Str"], ["Peak"]])
        #expect(
            card.bars.flatMap(\.bars).map(\.fill) == [.done, .done, .current] + Array(repeating: .upcoming, count: 8))
        #expect(card.bars.flatMap(\.bars).filter(\.isDeload).map(\.week) == [5, 9])
    }

    /// The week opens on the day the program says, Sunday, whatever day the run started on.
    @Test func theTilesAreTheProgramsWeek() throws {
        let card = OverviewCard(try .pillars())

        #expect(card.days.map(\.letter) == ["S", "M", "T", "W", "T", "F", "S"])
        #expect(card.days.map(\.isTrainingDay) == [false, true, true, false, true, true, true])
    }

    @Test func theBlockChangesWithTheWeek() throws {
        let card = OverviewCard(try .pillars(on: "2026-10-18"))

        #expect(card.headline == "Week 11")
        #expect(card.note == "of 11 · Peak")
    }

    /// Review focus: a run before its first day. There is no week to name yet.
    @Test func beforeItsFirstDayItSaysWhenItStarts() throws {
        let card = OverviewCard(try .pillars(on: "2026-08-02"))

        #expect(card.headline == "Starts Aug 3")
        #expect(card.note == "· 11 weeks")
        #expect(card.stats == [Stat(value: "Aug 3", label: "Starts"), Stat(value: "Oct 18", label: "Ends")])
    }

    /// Review focus: a run past its last week is still the run the app is on.
    @Test func pastItsLastWeekItSaysItIsFinished() throws {
        let card = OverviewCard(try .pillars(on: "2026-10-19"))

        #expect(card.headline == "Finished")
        #expect(card.note == "· 11 weeks")
        #expect(card.bars.flatMap(\.bars).map(\.fill) == Array(repeating: .done, count: 11))
    }
}
