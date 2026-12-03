import Core

/// The next-day pain check-in's rule: it asks about a run logged on the Run tab ("How's the pain today?", 0 to 10),
/// whatever the program (home-decisions turns 21 and 22, Locked: "run pain only ... program-independent"; Ben,
/// 2026-12-03: "runs only, starting now"). Its answer is the run's own Pain after (`LoggedRun.painAfter`), the field
/// the run's sheet writes: one answer, one place.
public enum PainCheckIn {
    /// The answer's scale: 0, none, to 10, the worst (turn 21: "0 to 10"). The migrations' `CHECK`s write it out
    /// too: a merged migration never changes, so a new scale is a new migration.
    public static let scale = 0...10

    /// The calendar days after the run's day it is asked on: the day after and the day after that. Turn 22 says 18 to
    /// 48 h, but a run has a day and no time, so hours cannot be counted from it; the Home demo asks on Thursday about
    /// Tuesday's run (plan 2026-12-03-run-check-in, NEEDS BEN 1).
    public static let daysAfter = 1...2

    /// Whether `run` is asked about on `today`: its Pain after not given ("no delayed rating", turn 22), and today
    /// one of `daysAfter` after its day.
    public static func isDue(_ run: LoggedRun, on today: Day) -> Bool {
        run.painAfter == nil && daysAfter.contains(today.days(since: run.day))
    }
}
