/// How the weeks of one of Ben's programs shape an exercise's sets: which weeks are deloads, which is the
/// Realization week, and the two lists his definitions write out week by week.
struct WeekShape {
    let weekCount: Int
    /// The weeks that are deloads, numbered from 1.
    let deloads: Set<Int>
    /// The Realization week. Nil for a program with none.
    let realization: Int?
    /// The rounds of Sunday's circuit, week by week.
    let circuit: [Int]
    /// Tuesday's easy run in minutes, week by week.
    let runMinutes: [Int]

    /// Functional Athlete and Pillars: eleven weeks, deloads in weeks 5 and 10, Realization last.
    static let elevenWeeks = Self(
        weekCount: 11,
        deloads: [5, 10],
        realization: 11,
        circuit: [3, 3, 4, 4, 2, 4, 4, 5, 5, 3, 6],
        runMinutes: [15, 15, 18, 20, 12, 20, 22, 22, 25, 12, 25])

    /// Pillars Hypertrophy: six weeks, no deload.
    static let sixWeeks = Self(
        weekCount: 6,
        deloads: [],
        realization: nil,
        circuit: [3, 3, 4, 4, 4, 4],
        runMinutes: [15, 15, 18, 20, 18, 20])

    /// `sets` of `amount` each week. A deload drops a set unless `deload` says how many it keeps, and does
    /// `deloadAmount` when that differs; the Realization week does `realization` sets when that differs.
    func weeks(
        _ amount: SetWork.Amount,
        sets: Int,
        deload: Int? = nil,
        realization last: Int? = nil,
        deloadAmount: SetWork.Amount? = nil
    ) -> [SetWork] {
        (1...weekCount).map { week in
            if deloads.contains(week) { return SetWork(sets: deload ?? sets - 1, deloadAmount ?? amount) }
            if week == realization { return SetWork(sets: last ?? sets, amount) }
            return SetWork(sets: sets, amount)
        }
    }

    /// The same `sets` of `amount` in every week, deloads included.
    func every(_ amount: SetWork.Amount, sets: Int) -> [SetWork] {
        Array(repeating: SetWork(sets: sets, amount), count: weekCount)
    }

    /// A member of Sunday's circuit: the week's rounds, each of `amount`.
    func rounds(_ amount: SetWork.Amount) -> [SetWork] {
        circuit.map { SetWork(sets: $0, amount) }
    }

    /// Tuesday's easy run: once, for the week's minutes.
    var run: [SetWork] {
        runMinutes.map { SetWork(sets: 1, .seconds($0 * Self.secondsInAMinute)) }
    }

    private static let secondsInAMinute = 60
}
