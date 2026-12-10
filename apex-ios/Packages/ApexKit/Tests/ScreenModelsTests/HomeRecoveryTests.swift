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

    /// A card read yesterday does not outlast a read that finds nothing today, nor one that fails.
    @Test func aCardIsTakenAwayWhenTheNextReadHasNoNumber() throws {
        let model = home(recovery: ByDay())
        #expect(model.recovery != nil)

        today.iso = "2026-08-21"
        model.refresh()
        #expect(model.recovery == nil)

        today.iso = "2026-08-20"
        model.refresh()
        #expect(model.recovery != nil)

        today.iso = "2026-08-22"
        model.refresh()
        #expect(model.recovery == nil)
    }

    /// What a source leaves out is left off the card, never written as 0, and what it reports out of range is held
    /// to 0 to 100.
    @Test func aReportWithPartsMissingShowsOnlyWhatItHas() throws {
        let card = try #require(home(recovery: Partial(gap: .sparse)).recovery)

        #expect(card.score == "100%")
        #expect(card.average == nil)
        #expect(card.sleep == nil)
        #expect(card.strain == nil)
        #expect(card.bars.map(\.fill) == [0, 0, 1])
    }

    /// Sleep and the 30-day average are held to 0 to 100 as the score is: every percentage of a source is shown one
    /// way (`RecoveryReport.shown(percent:)`).
    @Test func sleepAndTheAverageAreHeldAsTheScoreIs() throws {
        let card = try #require(home(recovery: Partial(gap: .outOfRange)).recovery)

        #expect(card.score == "100%")
        #expect(card.sleep == "100%")
        #expect(card.average == "30-day avg 0%")
    }

    /// WHOOP connected with nothing saved yet (the first launch after Connect, after a reinstall): the card is there,
    /// its numbers waiting as "–", with every line a full card has, so nothing moves when a reading arrives (Ben,
    /// 2026-12-10).
    @Test func connectedWithNothingSavedGivesTheWaitingCard() throws {
        let card = try #require(connectedHome(readings: false).recovery)

        #expect(card.isWaiting)
        #expect(card.score == "–")
        #expect(card.average == "30-day avg –")
        #expect(card.sleep == "–")
        #expect(card.strain == "–")
        #expect(card.source == "Whoop")
        #expect(card.bars.map(\.letter) == ["F", "S", "S", "M", "T", "W", "T"])
        #expect(card.bars.map(\.fill) == Array(repeating: 0, count: 7))
        #expect(card.bars.map(\.isToday) == [false, false, false, false, false, false, true])
    }

    /// The reading, once saved, takes the waiting card's place at the next read.
    @Test func aReadingReplacesTheWaitingCard() throws {
        let account = StandInAccount(.connected, hasReadings: false)
        let model = home(account: account)
        #expect(try #require(model.recovery).isWaiting)

        account.receiveReadings()
        model.refresh()

        let card = try #require(model.recovery)
        #expect(!card.isWaiting)
        #expect(card.score == "78%")
    }

    /// Connected, a source that cannot be read still keeps the card on Home, waiting, rather than take it away.
    @Test func connectedAndUnreadableGivesTheWaitingCard() throws {
        let model = home(recovery: Failing())
        model.recoveryAccount = StandInAccount(.connected)

        #expect(try #require(model.recovery).isWaiting)
    }

    /// Not connected, nothing changes: no number, no card.
    @Test(arguments: [RecoveryAccountStatus.notConnected, .signedOut, .unavailable])
    func unconnectedWithNoNumberGivesNoCard(status: RecoveryAccountStatus) {
        #expect(home(account: StandInAccount(status, hasReadings: false)).recovery == nil)
    }

    /// Home with WHOOP connected, with or without readings saved.
    private func connectedHome(readings: Bool) -> HomeModel {
        home(account: StandInAccount(.connected, hasReadings: readings))
    }

    /// Home as the app composes it in a Release build: the account's readings through the one switch, the account
    /// set after Home is made, so every test here holds that the card is right from that moment, before any update.
    private func home(account: StandInAccount) -> HomeModel {
        let model = home(recovery: RecoverySources.app(isDebugBuild: false, account: account))
        model.recoveryAccount = account
        return model
    }

    enum Gap: Sendable { case nothing, noScoreToday, endsYesterday, sparse, outOfRange }

    /// The sample on the mocks' Thursday, nothing on the Friday, and a failure on the Saturday.
    private struct ByDay: RecoverySource {
        let name = "By day"
        func recovery(on day: Day, days: Int) throws -> RecoveryReport? {
            switch day.iso {
            case "2026-08-21": return nil
            case "2026-08-22": throw Unreadable()
            default: return SampleRecovery().recovery(on: day, days: days)
            }
        }
    }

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
            case .sparse:
                let days = [
                    RecoveryReport.Score(day: day.adding(days: -2), percent: -5),
                    .init(day: day.adding(days: -1), percent: nil), .init(day: day, percent: 120),
                ]
                return RecoveryReport(days: days, thirtyDayAverage: nil, sleep: nil, strain: nil)
            case .outOfRange:
                return RecoveryReport(
                    days: [.init(day: day, percent: 120)], thirtyDayAverage: -4, sleep: 130, strain: nil)
            }
        }

        private func report(_ days: [RecoveryReport.Score]) -> RecoveryReport {
            RecoveryReport(days: days, thirtyDayAverage: 68, sleep: 84, strain: 6.2)
        }
    }
}
