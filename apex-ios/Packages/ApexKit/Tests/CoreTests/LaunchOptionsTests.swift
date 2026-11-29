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
}
