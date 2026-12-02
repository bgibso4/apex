import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Progress's Training tiles (progress-decisions, Locked "Training tiles" and "Training charts"; plan
/// 2026-12-02-progress, rules 16 to 20). The run is the sample Pillars from Monday 2026-08-03, seen on Thursday
/// 2026-08-20 unless a test says otherwise.
struct ProgressTrainingTests: ProgressTesting {
    let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
        try fixture.store.startRun(of: "pillars", on: day("2026-08-03"))
    }

    /// Program: a bar for each of the program's weeks, the week the run is in under way and the rest ahead; the big
    /// numbers are the averages of the training weeks, and the line under each is this week so far.
    @Test func trainingOnProgramIsTheProgramsWeeks() throws {
        try squat(week: 1, on: "2026-08-03", 300, rpe: 8)
        try squat(week: 2, on: "2026-08-10", 310, rpe: 7)
        let sets = try [1, 2].map {
            Double(try every("back-squat", week: $0, session: "lower-strength-squat", lift(1, 5)).count)
        }
        let model = model()
        model.pick(.program)

        let training = try page(model).training

        #expect(training.note == "Week 3 of 11")
        #expect(training.tiles.map(\.title) == ["Sets / week", "Sessions / week", "Avg RPE", "Time / week"])
        #expect(training.tiles.map(\.value) == ["\(Int(((sets[0] + sets[1]) / 2).rounded()))", "1.0", "7.5", "0 h 54"])
        #expect(training.tiles.map(\.unit) == ["avg", "avg of 5", "avg", "avg"])
        #expect(
            training.tiles.map(\.line) == [
                "This week 0 so far", "This week 0 of 5 so far", "This week –", "This week 0 h 00 so far",
            ])
        guard case .bars(let bars) = training.tiles[0].chart, case .spark(let spark) = training.tiles[2].chart else {
            Issue.record("Not the charts expected: \(training.tiles.map(\.chart))")
            return
        }
        #expect(bars.bars.map(\.kind) == [.training, .training, .underWay] + Array(repeating: .ahead, count: 8))
        // True to scale from zero, the tallest at five sixths of the track.
        let top = 1.2 * max(sets[0], sets[1])
        #expect(
            bars.bars.prefix(3).map { ($0.height * 100).rounded() }
                == [sets[0], sets[1], 0].map { ($0 / top * 100).rounded() })
        #expect(bars.average.map { ($0 * 100).rounded() } == ((sets[0] + sets[1]) / 2 / top * 100).rounded())
        // Avg RPE on 5 to 10 (20b): 8 is three fifths up, 7 two.
        #expect(spark.slots == 11)
        #expect(spark.points.map(\.slot) == [0, 1])
        #expect(spark.points.map { ($0.level * 10).rounded() } == [6, 4])
        #expect(spark.average.map { ($0 * 10).rounded() } == 5)
    }

    /// 6M: a bar for each calendar week the page touches, opening on the run's day, the week today is in under way
    /// and out of the average.
    @Test func trainingOnSixMonthsIsCalendarWeeks() throws {
        try squat(week: 1, on: "2026-08-03", 300)
        try squat(week: 2, on: "2026-08-10", 310)

        let training = try page(model()).training

        #expect(training.note == "3 weeks")
        guard case .bars(let bars) = training.tiles[1].chart else {
            Issue.record("Not bars: \(training.tiles[1].chart)")
            return
        }
        #expect(bars.bars.map(\.kind) == [.training, .training, .underWay])
        #expect(training.tiles[1].value == "1.0")
    }

    /// 1Y: a bar a month, the mean of the month's training weeks, the month under way outlined (21b). A deload
    /// week (Pillars' fifth) is in no average.
    @Test func trainingOnAYearIsByMonth() throws {
        try squat(week: 1, on: "2026-08-03", 300)
        try squat(week: 2, on: "2026-08-10", 310)
        try squat(week: 5, on: "2026-08-31", 250)
        fixture.clock.now = try #require(ISO8601DateFormatter().date(from: "2026-08-31T15:00:00Z"))
        try done(week: 5, session: "upper-strength-heavy-pull")
        fixture.today.iso = "2026-09-23"
        let model = model()
        model.pick(.year)

        let training = try page(model).training

        #expect(training.note == "8 weeks · by month")
        #expect(training.tiles[1].value == "1.0")
        guard case .bars(let bars) = training.tiles[1].chart else {
            Issue.record("Not bars: \(training.tiles[1].chart)")
            return
        }
        #expect(bars.bars.map(\.kind) == [.training, .underWay])
        #expect(training.tiles[1].line == "This week 0 of 5 so far")
    }

    /// An earlier page has no week under way: the line is its last week's.
    @Test func anEarlierPageSaysItsLastWeek() throws {
        try squat(week: 1, on: "2026-08-03", 300)
        fixture.today.iso = "2027-03-01"
        try squat(week: 2, on: "2027-02-22", 310)
        let model = model()
        model.back()

        #expect(try page(model).label == "Aug ’26 – Aug ’26")
        #expect(try page(model).training.tiles[0].line == "Last week 0")
    }

    /// A run ended early has the weeks it reached, not its program's eleven: ended Wednesday Aug 12, in week 2.
    @Test func aRunEndedEarlyHasTheWeeksItReached() throws {
        try squat(week: 1, on: "2026-08-03", 300)
        try fixture.store.endRun(on: day("2026-08-12"))
        let model = model()
        model.pick(.program)

        let training = try page(model).training

        #expect(training.note == "2 weeks")
        guard case .bars(let bars) = training.tiles[0].chart else {
            Issue.record("Sets is drawn as bars")
            return
        }
        #expect(bars.bars.map(\.kind) == [.training, .empty])
        #expect(training.tiles[1].line == "Last week 0 of 5")
    }

    /// Review focus 5: All is by month up to two years, by quarter to six, by half-year past that.
    @Test(arguments: [("2025-01-06", "by month"), ("2024-01-01", "by quarter"), ("2020-01-06", "by half-year")])
    func allsBarsGrowWithItsLength(first: String, grain: String) throws {
        try fixture.store.endRun(on: day("2026-08-03"))
        try fixture.store.startRun(of: "foundations", on: day(first))
        let start = try #require(ISO8601DateFormatter().date(from: "\(first)T12:00:00Z"))
        try fixture.store.startWorkout(week: 1, sessionID: "session-1", at: start, in: .gmt)
        try fixture.store.finishWorkout(at: start.addingTimeInterval(3600))
        let model = model()
        model.pick(.all)

        #expect(try page(model).training.note?.hasSuffix(" · \(grain)") == true)
    }
}
