import Foundation
import ScreenModels
import TestSupport
import Testing

/// Home's two earned cards as designed states, for the decisions page's cards 4 and 5.
struct HomeEarnedStatesTests {
    /// Home Explorations 13c: Thursday's Upper Strength · Heavy Pull, finished today in 54 minutes, is the evening
    /// card in Today's place.
    @Test func homeEveningIsTodaysSessionFinished() {
        let model = DesignedState.homeEvening.appModel()

        guard case .loaded(.active(let home)) = model.home.program, case .evening(let card) = home.today else {
            Issue.record("Home does not show the evening card: \(model.home.program)")
            return
        }
        #expect(card.title == "Upper Strength · Heavy Pull")
        #expect(card.date == "Thursday, Aug 20")
        #expect(card.stats.first == SummaryStat([.number("54"), .unit(" min")], label: "Time"))
        #expect(card.stats.dropFirst().first == SummaryStat([.number("18")], label: "Sets"))
        // 13c draws no check-in: Tuesday's run has its Pain after.
        #expect(model.home.checkIn.card == .loaded(nil))
    }

    /// Home Explorations 15a in 18a's Home: Pillars past its eleventh week, the celebration card above Up next.
    @Test func homeProgramCompleteIsTheRunFinished() {
        let model = DesignedState.homeProgramComplete.appModel()

        guard case .loaded(.active(let home)) = model.home.program, let card = home.celebration else {
            Issue.record("Home does not show the celebration card: \(model.home.program)")
            return
        }
        #expect(card.name == "Pillars")
        #expect(card.ran == "11 weeks · Aug 3 – Oct 18")
        #expect(card.stats.first == SummaryStat([.number("91"), .unit("%")], label: "Adherence"))
        // The mock's misses, weeks 2, 7, 9 and 11, leave weeks 3 to 6 the longest run of full weeks.
        #expect(card.stats.last == SummaryStat([.number("4"), .unit(" wks")], label: "Best streak"))
    }
}
