import Core
import Foundation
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

/// With a wearable's account: its readings while connected, in both builds; otherwise what the build had before.
struct ConnectedRecoveryTests {
    private let thursday = Day(Date(timeIntervalSince1970: 1_787_227_200), in: .gmt)

    @Test(arguments: [true, false])
    func aConnectedAccountIsReadInEitherBuild(isDebugBuild: Bool) throws {
        let source = try #require(RecoverySources.app(isDebugBuild: isDebugBuild, account: StandInAccount(.connected)))
        #expect(source.name == "Whoop")
        #expect(try source.recovery(on: thursday, days: 7)?.days.last?.percent == 78)
    }

    @Test(arguments: [RecoveryAccountStatus.notConnected, .signedOut, .unavailable])
    func unconnectedADebugBuildKeepsTheSample(status: RecoveryAccountStatus) throws {
        let source = try #require(RecoverySources.app(isDebugBuild: true, account: StandInAccount(status)))
        #expect(source.name == "Sample")
        #expect(try source.recovery(on: thursday, days: 7) != nil)
    }

    @Test func unconnectedAReleaseBuildReadsNothing() throws {
        let source = try #require(RecoverySources.app(isDebugBuild: false, account: StandInAccount(.notConnected)))
        #expect(try source.recovery(on: thursday, days: 7) == nil)
    }

    @Test func disconnectingSwitchesTheNextRead() throws {
        let account = StandInAccount(.connected)
        let source = try #require(RecoverySources.app(isDebugBuild: true, account: account))
        try account.disconnect()
        #expect(source.name == "Sample")
    }
}
