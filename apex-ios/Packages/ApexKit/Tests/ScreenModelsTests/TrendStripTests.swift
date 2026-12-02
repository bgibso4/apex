import Core
import Foundation
import ScreenModels
import TestSupport
import Testing
import Training

/// The strip under the est. 1RM graph (exercise-detail-notes, "Program blocks on the graph"; APEX README, "Program
/// blocks on the est. 1RM graph"). Summit's blocks: Base 4 weeks and Build 4, each ending on a deload, Peak 3, Test 1.
struct TrendStripTests {
    private let today = day("2026-12-01")

    /// Runs are given the newest first, as Progress holds them.
    private func run(_ id: String, from start: String, endedOn: String? = nil) throws -> ProgressRun {
        let run = ProgramRun(programID: id, startedOn: day(start))
        return ProgressRun(
            RunProgress(run: run, of: try Program.sample(id), on: today), endedOn: endedOn.map(day))
    }

    /// One segment per block, a deload split off nearly blank, greys by the block's place in its program.
    @Test func aSegmentPerBlockWithItsDeloadSplitOff() throws {
        let strip = TrendStrip(
            runs: [try run("summit", from: "2026-06-07")], over: day("2026-06-07")...day("2026-08-29"))

        #expect(strip.segments.map(\.name) == ["Base", nil, "Build", nil, "Peak", "Test"])
        #expect(strip.segments.map(\.shade) == [.first, .deload, .second, .deload, .third, .third])
        #expect(
            strip.segments.map(\.readout) == [
                "Summit · Base", "Summit · Deload", "Summit · Build", "Summit · Deload", "Summit · Peak",
                "Summit · Test",
            ])
        #expect(strip.segments.first?.start == 0)
        #expect(strip.segments.last?.end == 1)
        #expect(zip(strip.segments, strip.segments.dropFirst()).allSatisfy { $0.end == $1.start })
    }

    /// A segment is cut at the period's ends; one wholly outside it is not drawn.
    @Test func segmentsAreCutToThePeriod() throws {
        let strip = TrendStrip(
            runs: [try run("summit", from: "2026-06-07")], over: day("2026-07-10")...day("2026-08-08"))

        #expect(strip.segments.map(\.name) == ["Build", nil, "Peak"])
        #expect(strip.segments.first?.start == 0)
        #expect(strip.segments.last?.end == 1)
    }

    /// The first segment of each program is set apart by a wider gap.
    @Test func eachProgramOpensWithAWiderGap() throws {
        let strip = TrendStrip(
            runs: [
                try run("anchor", from: "2026-05-31"), try run("rebuild", from: "2026-05-03", endedOn: "2026-05-30"),
            ],
            over: day("2026-05-03")...day("2026-07-11"))

        #expect(strip.segments.map(\.name) == ["Rebuild", "Volume", "Strength", "Test"])
        #expect(strip.segments.map(\.opensProgram) == [true, true, false, false])
    }

    /// Past ten blocks the strip shows programs, while the readout still names program · block. A deload is not a
    /// block: two Summits, eight blocks, still show their blocks.
    @Test func pastTenBlocksTheStripShowsPrograms() throws {
        let two = TrendStrip(
            runs: [
                try run("summit", from: "2026-05-24"), try run("summit", from: "2026-03-01", endedOn: "2026-05-23"),
            ],
            over: day("2026-03-01")...day("2026-08-15"))
        let three = TrendStrip(
            runs: [
                try run("summit", from: "2026-08-16"), try run("summit", from: "2026-05-24", endedOn: "2026-08-15"),
                try run("summit", from: "2026-03-01", endedOn: "2026-05-23"),
            ],
            over: day("2026-03-01")...day("2026-11-07"))

        #expect(two.segments.count == 12)
        #expect(three.segments.map(\.name) == ["Summit", "Summit", "Summit"])
        #expect(three.segments.map(\.shade) == [.first, .first, .first])
        #expect(three.readout(on: day("2026-08-10")) == "Summit · Test")
        #expect(three.segment(on: day("2026-08-10")) == 1)
    }

    @Test func aDayFindsItsSegmentAndItsReadout() throws {
        let strip = TrendStrip(
            runs: [try run("summit", from: "2026-06-07")], over: day("2026-06-07")...day("2026-08-29"))

        #expect(strip.segment(on: day("2026-07-03")) == 1)
        #expect(strip.readout(on: day("2026-07-03")) == "Summit · Deload")
        #expect(strip.segment(on: day("2026-09-20")) == nil)
    }
}
