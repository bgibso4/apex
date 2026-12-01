import Core
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Home's Recovery card, read from a recovery source through its gateway (`RecoverySource`). The day is the Home
/// demo's Thursday, 2026-08-20.
struct HomeRecoveryTests {
    private let store: Store
    private let today = Today("2026-08-20")

    init() throws {
        store = try Store(.inMemory)
    }

    private func home(recovery: (any RecoverySource)?) -> HomeModel {
        let today = today
        return HomeModel(
            programs: ProgramsModel(programs: Program.samples, storage: store) { today.day }, recovery: recovery)
    }

    /// The sample source gives the Home demo's card: 78%, its 30-day average, the seven days' bars with today's
    /// lit, sleep and strain, and the source's name.
    @Test func aSourceGivesTheCard() throws {
        let card = try #require(home(recovery: SampleRecovery()).recovery)

        #expect(card.score == "78%")
        #expect(card.average == "30-day avg 68%")
        #expect(card.bars.map(\.letter) == ["F", "S", "S", "M", "T", "W", "T"])
        #expect(card.bars.map(\.isToday) == [false, false, false, false, false, false, true])
        #expect(card.bars.map(\.fill) == [0.66, 0.64, 0.57, 0.74, 0.53, 0.68, 0.78])
        #expect(card.sleep == "84%")
        #expect(card.strain == "6.2")
        #expect(card.source == "Sample")
    }

    /// Recovery is shown every day, in every state of Home (home-decisions: "Identical 6a in every Home state"):
    /// with no program, and with one.
    @Test func theCardIsThereWithOrWithoutAProgram() throws {
        #expect(home(recovery: SampleRecovery()).recovery != nil)

        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
        try store.pauseRun(on: today.day)
        #expect(home(recovery: SampleRecovery()).recovery != nil)
    }

    /// A build with no source (Release, until Whoop's exists) has no card, and never a card of zeros.
    @Test func noSourceGivesNoCard() {
        #expect(home(recovery: nil).recovery == nil)
    }

    /// A source that cannot be read: no card, and Home's other cards stay. The design has no form without a number.
    @Test func aSourceThatFailsGivesNoCard() {
        #expect(home(recovery: Failing()).recovery == nil)
    }

    /// A source with nothing for today, or whose last day is not today: no card, never yesterday's number as today's.
    @Test(arguments: [Gap.nothing, .noScoreToday, .endsYesterday])
    func aSourceWithNoNumberForTodayGivesNoCard(gap: Gap) {
        #expect(home(recovery: Partial(gap: gap)).recovery == nil)
    }

    /// The day is read again with Home: the bars end on the new today.
    @Test func theCardFollowsTheDay() throws {
        let model = home(recovery: SampleRecovery())
        today.iso = "2026-08-21"

        model.refresh()

        #expect(try #require(model.recovery).bars.last?.letter == "F")
    }

    enum Gap: Sendable { case nothing, noScoreToday, endsYesterday }

    private struct Unreadable: Error {}

    private struct Failing: RecoverySource {
        let name = "Failing"
        func recovery(on day: Day, days: Int) throws -> RecoveryReport? { throw Unreadable() }
    }

    private struct Partial: RecoverySource {
        let gap: Gap
        let name = "Partial"
        func recovery(on day: Day, days: Int) -> RecoveryReport? {
            switch gap {
            case .nothing:
                return nil
            case .noScoreToday:
                return report([.init(day: day, percent: nil)])
            case .endsYesterday:
                return report([.init(day: day.adding(days: -1), percent: 70)])
            }
        }

        private func report(_ days: [RecoveryReport.Score]) -> RecoveryReport {
            RecoveryReport(days: days, thirtyDayAverage: 68, sleep: 84, strain: 6.2)
        }
    }
}
