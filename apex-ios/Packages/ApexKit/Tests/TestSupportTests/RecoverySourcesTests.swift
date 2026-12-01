import Core
import TestSupport
import Testing
import Training

/// Which recovery source the app is composed with: the sample in a Debug build, which the phone runs today, and none
/// in a Release build, so the sample's numbers never reach a build Ben trains with as if they were his.
struct RecoverySourcesTests {
    @Test func aDebugBuildReadsTheSample() throws {
        let source = try #require(RecoverySources.app(isDebugBuild: true))

        #expect(source.name == "Sample")
    }

    @Test func aReleaseBuildHasNoSource() {
        #expect(RecoverySources.app(isDebugBuild: false) == nil)
    }

    /// The same numbers every time, dated from the day asked for, oldest first and ending on it.
    @Test func theSampleIsTheSameEveryDay() throws {
        let thursday = try #require(Day(iso: "2026-08-20"))
        let friday = thursday.adding(days: 1)

        let first = try #require(SampleRecovery().recovery(on: thursday, days: 7))
        let second = try #require(SampleRecovery().recovery(on: friday, days: 7))

        #expect(first.days.map(\.percent) == second.days.map(\.percent))
        #expect(first.days.map(\.percent) == [66, 64, 57, 74, 53, 68, 78])
        #expect(first.days.first?.day == thursday.adding(days: -6))
        #expect(first.days.last?.day == thursday)
        #expect(second.days.last?.day == friday)
        #expect(first.thirtyDayAverage == 68)
        #expect(first.sleep == 84)
        #expect(first.strain == 6.2)
    }
}
