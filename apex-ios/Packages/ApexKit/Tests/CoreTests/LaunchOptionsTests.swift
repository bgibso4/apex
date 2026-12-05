import Core
import Testing

struct LaunchOptionsTests {
    @Test func uiTestFlagIsReadInADebugBuild() {
        #expect(LaunchOptions(arguments: ["Apex", "-UITest"], isDebugBuild: true).isUITest)
    }

    @Test func aReleaseBuildIgnoresEveryFlag() {
        #expect(!LaunchOptions(arguments: ["Apex", "-UITest"], isDebugBuild: false).isUITest)
    }

    @Test func noFlagsMeansDefaults() {
        #expect(!LaunchOptions(arguments: ["Apex"], isDebugBuild: true).isUITest)
    }

    @Test func unknownFlagsAreIgnored() {
        #expect(
            !LaunchOptions(arguments: ["Apex", "-NSDocumentRevisionsDebugMode", "YES"], isDebugBuild: true).isUITest)
    }

    @Test func theStateNameFollowsItsFlag() {
        #expect(
            LaunchOptions(arguments: ["Apex", "-State", "home.noProgram"], isDebugBuild: true).stateName
                == "home.noProgram")
    }

    @Test func aStateFlagWithNoValueIsNoState() {
        #expect(LaunchOptions(arguments: ["Apex", "-State"], isDebugBuild: true).stateName == nil)
    }

    @Test func aReleaseBuildIgnoresTheStateFlag() {
        #expect(LaunchOptions(arguments: ["Apex", "-State", "home.noProgram"], isDebugBuild: false).stateName == nil)
    }

    @Test func freshDataIsReadUnderAUITest() {
        #expect(LaunchOptions(arguments: ["Apex", "-UITest", "-FreshData"], isDebugBuild: true).startsFresh)
    }

    /// The flag empties a database. Without `-UITest` the database is the real one, so alone it does nothing.
    @Test func freshDataAloneDoesNothing() {
        #expect(!LaunchOptions(arguments: ["Apex", "-FreshData"], isDebugBuild: true).startsFresh)
    }

    @Test func aUITestKeepsItsDataUnlessItAsks() {
        #expect(!LaunchOptions(arguments: ["Apex", "-UITest"], isDebugBuild: true).startsFresh)
    }

    @Test func aReleaseBuildIgnoresFreshData() {
        #expect(!LaunchOptions(arguments: ["Apex", "-UITest", "-FreshData"], isDebugBuild: false).startsFresh)
    }

    @Test func weightAndDistanceFlagsNameAUnit() {
        let options = LaunchOptions(arguments: ["Apex", "-Weight", "kg", "-Distance", "km"], isDebugBuild: true)

        #expect(options.weightUnit == .kilograms)
        #expect(options.distanceUnit == .kilometers)
    }

    @Test func noUnitFlagsLeaveTheSettingsAlone() {
        let options = LaunchOptions(arguments: ["Apex"], isDebugBuild: true)

        #expect(options.weightUnit == nil)
        #expect(options.distanceUnit == nil)
    }

    @Test func aUnitFlagWithAValueThatIsNoUnitIsIgnored() {
        let options = LaunchOptions(arguments: ["Apex", "-Weight", "stone", "-Distance"], isDebugBuild: true)

        #expect(options.weightUnit == nil)
        #expect(options.distanceUnit == nil)
    }

    @Test func aReleaseBuildIgnoresTheUnitFlags() {
        #expect(LaunchOptions(arguments: ["Apex", "-Weight", "kg"], isDebugBuild: false).weightUnit == nil)
    }

    /// `-Maxes`: a fresh UI test database starts with an est. 1RM for each main lift, so Start asks for none.
    @Test func maxesIsReadOnlyWithAFreshUITestDatabase() {
        #expect(LaunchOptions(arguments: ["Apex", "-UITest", "-FreshData", "-Maxes"], isDebugBuild: true).storesMaxes)
        #expect(!LaunchOptions(arguments: ["Apex", "-UITest", "-Maxes"], isDebugBuild: true).storesMaxes)
        #expect(!LaunchOptions(arguments: ["Apex", "-Maxes"], isDebugBuild: true).storesMaxes)
        #expect(!LaunchOptions(arguments: ["Apex", "-UITest", "-FreshData"], isDebugBuild: true).storesMaxes)
        #expect(
            !LaunchOptions(arguments: ["Apex", "-UITest", "-FreshData", "-Maxes"], isDebugBuild: false).storesMaxes)
    }

    /// `-RunTwoDaysAgo`: a fresh UI test database starts with a run dated two days back and no Pain after, so Home's
    /// check-in asks about it (`CheckInJourneyTests`; plan 2026-12-03-run-check-in).
    @Test func runTwoDaysAgoIsReadOnlyWithAFreshUITestDatabase() {
        let flag = "-RunTwoDaysAgo"
        #expect(
            LaunchOptions(arguments: ["Apex", "-UITest", "-FreshData", flag], isDebugBuild: true).logsRunTwoDaysAgo)
        #expect(!LaunchOptions(arguments: ["Apex", "-UITest", flag], isDebugBuild: true).logsRunTwoDaysAgo)
        #expect(!LaunchOptions(arguments: ["Apex", flag], isDebugBuild: true).logsRunTwoDaysAgo)
        #expect(!LaunchOptions(arguments: ["Apex", "-UITest", "-FreshData"], isDebugBuild: true).logsRunTwoDaysAgo)
        #expect(
            !LaunchOptions(arguments: ["Apex", "-UITest", "-FreshData", flag], isDebugBuild: false).logsRunTwoDaysAgo)
    }

    /// `-Running <program id>`: a fresh UI test database starts with that program running, so a journey that only
    /// needs one does not walk Start.
    @Test func runningIsReadOnlyWithAFreshUITestDatabase() {
        let fresh = ["Apex", "-UITest", "-FreshData", "-Running", "pillars"]
        #expect(LaunchOptions(arguments: fresh, isDebugBuild: true).runningProgramID == "pillars")
        #expect(
            LaunchOptions(arguments: ["Apex", "-UITest", "-Running", "pillars"], isDebugBuild: true).runningProgramID
                == nil)
        #expect(LaunchOptions(arguments: ["Apex", "-Running", "pillars"], isDebugBuild: true).runningProgramID == nil)
        #expect(
            LaunchOptions(arguments: ["Apex", "-UITest", "-FreshData", "-Running"], isDebugBuild: true).runningProgramID
                == nil)
        #expect(LaunchOptions(arguments: fresh, isDebugBuild: false).runningProgramID == nil)
    }

    /// `-Today <yyyy-mm-dd>`, with `-UITest` (fresh data or not, so a launch after a kill keeps the day): the day the
    /// app's clock is moved to, so a journey's day is the same whatever day it runs.
    @Test func todayIsReadOnlyUnderAUITest() {
        let flags = ["Apex", "-UITest", "-Today", "2026-08-20"]
        #expect(LaunchOptions(arguments: flags, isDebugBuild: true).today == Day(iso: "2026-08-20"))
        #expect(LaunchOptions(arguments: ["Apex", "-Today", "2026-08-20"], isDebugBuild: true).today == nil)
        #expect(LaunchOptions(arguments: ["Apex", "-UITest", "-Today", "Thursday"], isDebugBuild: true).today == nil)
        #expect(LaunchOptions(arguments: ["Apex", "-UITest", "-Today"], isDebugBuild: true).today == nil)
        #expect(LaunchOptions(arguments: flags, isDebugBuild: false).today == nil)
    }
}
