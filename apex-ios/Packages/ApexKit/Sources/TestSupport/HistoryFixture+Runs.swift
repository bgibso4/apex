import Core
import ScreenModels
import Store
import Training

extension HistoryFixture {
    /// One of the demos' runs: its day, miles and minutes.
    private struct SampleRun {
        let day: Day
        let miles: Double
        let minutes: Int
    }

    /// The demos' runs (History Demo `:260`, `:277–278`; Calendar Demo `:155`, `:182–183`), through `end`: on each
    /// Friday of Pillars with its session done, 3.0 to 3.2 mi (`3 + dd % 3 × 0.1`) in 28 to 31 min (`28 + dd % 4`);
    /// and the five others, the demo's `RUNS` (its months count from 0).
    static func writeRuns(into store: Store, through end: Day = last, missed: Set<Day> = missed) throws {
        var runs = [
            SampleRun(day: .fixture("2026-07-26"), miles: 3.5, minutes: 34),
            SampleRun(day: .fixture("2026-08-09"), miles: 3.8, minutes: 37),
            SampleRun(day: .fixture("2026-08-16"), miles: 4.2, minutes: 41),
            SampleRun(day: .fixture("2026-09-06"), miles: 4.6, minutes: 44),
            SampleRun(day: .fixture("2026-09-20"), miles: 3.9, minutes: 36),
        ]
        var day = pillarsStart
        while day <= end {
            let date = Int(day.iso.suffix(2)) ?? 1
            if day.weekday == .friday, !missed.contains(day) {
                runs.append(SampleRun(day: day, miles: 3 + Double(date % 3) * 0.1, minutes: 28 + date % 4))
            }
            day = day.adding(days: 1)
        }
        for run in runs where run.day <= end {
            try store.saveRun(
                LoggedRun(day: run.day, meters: Measures.meters(run.miles, in: .miles), seconds: run.minutes * 60))
        }
    }
}
