import Core
import Foundation
import ScreenModels
import Training

extension LoggedRun {
    /// The Run demo's twelve runs (design/export/app/run.dc.html), newest first, dated back from `today` as the
    /// demo's are from Thu, Aug 20: the newest two days before it, the oldest 75 days before. Sample runs, never Ben's.
    public static func samples(endingOn today: Day) -> [Self] {
        let runs = [
            Sample(2, 3.4, 1_920, during: 2, after: 3, rpe: 7, note: "Felt good. New shoes."),
            Sample(5, 5.2, 3_090, .outside, during: 3, after: 3, rpe: 8),
            Sample(13, 3.6, 2_080, during: 2, after: 2, rpe: 6),
            Sample(19, 3.8, 2_205, hasIntervals: true, during: 2, after: 2, rpe: 8, note: "6 × 1 min pickups."),
            Sample(27, 4.0, 2_330, .outside, during: 2, after: 3, rpe: 7),
            Sample(33, 3.5, 2_050, during: 2, after: 2),
            Sample(40, 3.2, 1_760, hasIntervals: true, during: 3, after: 4, rpe: 9),
            Sample(44, 2.4, 1_410, during: 2, after: 2, rpe: 6),
            Sample(47, 3.4, 2_000, .outside, during: 2, after: 3, rpe: 7),
            Sample(54, 3.1, 1_835, during: 3, after: 3, rpe: 7),
            Sample(68, 3.2, 1_910, during: 3, after: 3),
            Sample(75, 3.0, 1_790, .outside, during: 3, after: 4, rpe: 7),
        ]
        return runs.enumerated().map { index, run in
            Self(
                id: UUID(uuidString: String(format: "00000000-0000-4000-8000-%012d", index + 1)) ?? UUID(),
                day: today.adding(days: -run.daysBack),
                meters: Measures.meters(run.miles, in: .miles),
                seconds: run.seconds,
                place: run.place,
                hasIntervals: run.hasIntervals,
                painDuring: run.during,
                painAfter: run.after,
                rpe: run.rpe,
                note: run.note
            )
        }
    }

    /// A sample run as the demo writes it: days before today, miles and seconds.
    private struct Sample {
        let daysBack: Int
        let miles: Double
        let seconds: Int
        let place: Place
        let hasIntervals: Bool
        let during: Int
        let after: Int
        let rpe: Int?
        let note: String?

        init(
            _ daysBack: Int,
            _ miles: Double,
            _ seconds: Int,
            _ place: Place = .treadmill,
            hasIntervals: Bool = false,
            during: Int,
            after: Int,
            rpe: Int? = nil,
            note: String? = nil
        ) {
            self.daysBack = daysBack
            self.miles = miles
            self.seconds = seconds
            self.place = place
            self.hasIntervals = hasIntervals
            self.during = during
            self.after = after
            self.rpe = rpe
            self.note = note
        }
    }
}
