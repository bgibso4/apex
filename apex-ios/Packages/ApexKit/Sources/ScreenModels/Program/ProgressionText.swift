import Foundation
import Training

/// How Progression words a main lift's work: the one place its tab, the lift sheet and the block sheet take their
/// text from. Design: APEX README, Program preview ("5×5 · 260 lb → 3×2 · 340 lb"); the block labels and the test
/// week are the preview demo's (design/export/app/preview.dc.html).
nonisolated enum ProgressionText {
    /// Sets of reps at a percentage: a week's work that plans a weight.
    struct Planned: Equatable {
        let sets: Int
        let reps: Int
        let percent: Double

        /// "5×5".
        var scheme: String { "\(sets)×\(reps)" }
    }

    /// A week of a main lift, with whether the week is a deload.
    typealias Week = (work: MainLift.Work, isDeload: Bool)

    /// What a lift, or a block of its weeks, reads as when it plans no weight.
    static let heavySingle = "A heavy single"
    /// A value a block does not have.
    static let none = "None"
    /// The app's rule for accessories (overview-decisions, turn 8).
    static let stepUp = "step up when easy"

    /// "5×5", or "Heavy single" for a week that tests.
    static func scheme(of work: MainLift.Work) -> String {
        planned(work)?.scheme ?? "Heavy single"
    }

    /// "72.5%", "70%".
    static func percent(_ value: Double) -> String { number(value) + "%" }

    /// A lift's weeks from the first working week to the last, as weights of `max` (pounds) in the Weight
    /// setting's unit or, with none, in percentages: "5×5 · 260 lb → 3×2 · 340 lb". What the two ends share is
    /// said once: "4×8 · 79 → 84%", "3×3 · 90%". A load added to the body is signed: "4×8 · +25 → +27 lb"
    /// (`Measures.load`).
    static func span(of weeks: [Week], max: Double?, lift: Exercise, measures: Measures) -> String {
        guard let (first, last) = ends(of: weeks) else { return heavySingle }
        let unit = max == nil ? "%" : " \(measures.weightUnit)"
        let amounts = [first, last].map { planned in
            max.map { measures.load(measures.plannedWeight(percent: planned.percent, of: $0), as: lift.weight) }
                ?? number(planned.percent)
        }
        if first.scheme != last.scheme {
            return "\(first.scheme) · \(amounts[0])\(unit) → \(last.scheme) · \(amounts[1])\(unit)"
        }
        return amounts[0] == amounts[1]
            ? "\(first.scheme) · \(amounts[0])\(unit)" : "\(first.scheme) · \(amounts[0]) → \(amounts[1])\(unit)"
    }

    /// A lift's work in the week a run is in, as a weight of `max` (pounds) in the Weight setting's unit or, with
    /// none, as its percentage: "This week 4×7 · 260 lb" (the overview demo's line), "This week 4×7 · +29 lb" for a
    /// load added to the body (Ben, 2026-12-05, issue 375). A week that tests plans no weight: "Heavy single this
    /// week".
    static func thisWeek(_ work: MainLift.Work, max: Double?, lift: Exercise, measures: Measures) -> String {
        guard let planned = planned(work) else { return "\(scheme(of: work)) this week" }
        let amount =
            max.map { measures.loadWithUnit(measures.plannedWeight(percent: planned.percent, of: $0), as: lift.weight) }
            ?? percent(planned.percent)
        return "This week \(planned.scheme) · \(amount)"
    }

    /// The sets and reps of the same span, with no weight: "4×8", "5×5 → 3×2".
    static func schemes(of weeks: [Week]) -> String {
        guard let (first, last) = ends(of: weeks) else { return heavySingle }
        return first.scheme == last.scheme ? first.scheme : "\(first.scheme) → \(last.scheme)"
    }

    /// The work of a week that plans a weight. Nil for a week that tests.
    static func planned(_ work: MainLift.Work) -> Planned? {
        guard case .sets(let sets, let reps, let percent) = work else { return nil }
        return Planned(sets: sets, reps: reps, percent: percent)
    }

    /// The first and last weeks that plan a weight. A deload is an end only where every such week is one. Nil
    /// where no week plans a weight.
    private static func ends(of weeks: [Week]) -> (first: Planned, last: Planned)? {
        let planning = weeks.compactMap { week in planned(week.work).map { (planned: $0, isDeload: week.isDeload) } }
        let working = planning.filter { !$0.isDeload }
        let ends = working.isEmpty ? planning : working
        guard let first = ends.first, let last = ends.last else { return nil }
        return (first.planned, last.planned)
    }

    /// A number with a decimal only when it has one. English, as the app is.
    private static func number(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)).grouping(.never).locale(.english))
    }
}

nonisolated extension Program {
    /// The weeks of `lift` that the block at `index` holds, each with whether it is a deload.
    func weeks(of lift: MainLift, inBlock index: Int) -> [ProgressionText.Week] {
        zip(weeks(ofBlock: index), blocks[index].weeks).compactMap { number, week in
            lift.weeks.indices.contains(number - 1) ? (lift.weeks[number - 1], week.isDeload) : nil
        }
    }

    /// Every week of `lift`, each with whether it is a deload.
    func weeks(of lift: MainLift) -> [ProgressionText.Week] {
        blocks.indices.flatMap { weeks(of: lift, inBlock: $0) }
    }
}
