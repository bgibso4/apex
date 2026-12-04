import Foundation
import Training

/// The set editor (APEX README, "Workout session, set editor", "time editor"): a set's weight and what it produces
/// (its reps, its meters, or its time on two wheels, minutes and seconds) on wheels, or typed (123), kept for this set or the remaining sets on ✓. A value: the model keeps it
/// while the sheet is open, and the screen changes it through a binding. Nothing is written until ✓.
public nonisolated struct SetEditor: Equatable, Sendable {
    /// ✓ keeps the numbers for the set opened, or for it and every later set not logged yet: never for a logged
    /// set other than the one opened (Ben, 2026-12-01: "You're not going to want to go back and change one that
    /// you already did"; the export says All sets).
    public enum Scope: Hashable, Sendable {
        case thisSet
        case remainingSets
    }

    /// What a set produces, beside its weight: its own wheel and field.
    public enum Produces: Hashable, Sendable {
        case reps
        /// A distance, alone or carried (Ben, 2026-12-01, decision 7: 4A).
        case meters
        /// A time: the time editor, a wheel of minutes and one of seconds.
        case seconds
    }

    /// ◎ the wheels, 123 the fields over the number pad.
    public enum Mode: Hashable, Sendable {
        case wheels
        case typing
    }

    public let exerciseID: Exercise.ID
    public let number: Int
    /// The exercise takes a weight: the weight wheel shows.
    public let takesWeight: Bool
    /// The Weight setting: the weight is on its wheel and typed in its unit, and kept as typed (issue 262, 4).
    let measures: Measures
    public let produces: Produces
    /// ✓ needs what it produces: its reps (`LiveWorkout.Entry.takesReps`), its meters or its time.
    private let needsAmount: Bool
    /// In the Weight setting's unit.
    public var weight: Double?
    /// The set opened: its weight, pounds and kilograms whole, is what a weight left as it opened keeps.
    private let opened: SetValues
    /// Its reps, its meters, or its time in seconds.
    public var amount: Int?
    public var scope = Scope.thisSet
    /// Opened by a tick on a set that could not be logged yet (no weight): ✓ then logs the set, or starts it on a
    /// timed card, as the tick meant (Ben's report from the phone, 2026-12-01: a tick that did nothing read as
    /// logging broken).
    let ticksOnKeep: Bool
    public var mode: Mode {
        didSet {
            switch mode {
            case .typing: fillFields()
            case .wheels: anchor = amount ?? 0
            }
        }
    }
    /// The distance or time a wheel is counted from: the one there when it opened, or the one typed before ◎.
    /// Spinning never moves it, so the wheel keeps its rows under the finger.
    private var anchor: Int
    /// The seconds wheel's step: the exercise's (`Exercise.Timing.step`).
    private let secondsStep: Int
    /// What the fields hold while typing, kept as typed, so "62." can become "62.5". The numbers are what they
    /// read: a field cleared or holding what is not a number holds none.
    public private(set) var weightText = ""
    public private(set) var amountText = ""

    /// The wheel's step: 2.5 lb (Ben, 2026-12-01, 10: the lead's reading), 1.25 kg (units plan, NEEDS BEN 2: the
    /// smallest pair of plates).
    var step: Double { measures.units.weight == .kilograms ? 1.25 : 2.5 }
    /// The heaviest weight on the wheel, 1000 lb or 450 kg; a heavier one is typed.
    var heaviest: Double { measures.units.weight == .kilograms ? 450 : 1000 }
    /// Reps on the wheel.
    static let repsOnWheel = 0...50
    /// How many steps of meters the wheel runs past the distance there; more is typed.
    static let metersStepsAbove = 20
    /// What a field takes, under each: a typo of a few more digits is no number, as a weight past the table's
    /// 10,000 lb is.
    static let mostReps = 1000
    static let mostMeters = 100_000
    /// A time typed as digits, "130" for 1:30, is under a hundred minutes, so it shows again as the four digits
    /// it fits in.
    static let mostTime = 100 * 60
    /// Minutes on the wheel; more are typed.
    static let minutesOnWheel = 0...59

    init(
        _ entry: LiveWorkout.Entry, number: Int, values: SetValues, measures: Measures, ticksOnKeep: Bool = false
    ) {
        exerciseID = entry.exercise.id
        self.measures = measures
        opened = values
        self.number = number
        self.ticksOnKeep = ticksOnKeep
        takesWeight = entry.exercise.takesWeight
        secondsStep = entry.exercise.timing?.step ?? 1
        if entry.takesMeters {
            produces = .meters
            needsAmount = true
            amount = values.meters
        } else if entry.isClocked {
            produces = .seconds
            needsAmount = true
            amount = values.seconds
        } else {
            produces = .reps
            needsAmount = entry.takesReps
            amount = values.reps
        }
        anchor = amount ?? 0
        weight = measures.shownWeight(of: values)
        // A weight not known yet has no place on the wheel to start from: it is typed (NEEDS BEN).
        mode = takesWeight && values.pounds == nil ? .typing : .wheels
        fillFields()
    }

    /// ✓ keeps only numbers: a weight where the exercise takes one, reps where its sets are of reps, meters where
    /// they are distances, and a time where they are timed: more than 0:00, which would run out as it started.
    public var canKeep: Bool {
        (!takesWeight || weight != nil) && (!needsAmount || amount != nil)
            && (produces != .seconds || (amount ?? 0) > 0)
    }

    /// The caption under its wheel and field: "reps", "meters"; "time", under the time's two wheels.
    public var amountCaption: String {
        switch produces {
        case .reps: "reps"
        case .meters: "meters"
        case .seconds: "time"
        }
    }

    /// "Set 1".
    public var title: String { "Set \(number)" }

    /// "lb", "kg": under the weight's wheel and field.
    public var weightCaption: String { measures.weightUnit }

    /// The weight wheel: every 2.5 lb (1.25 kg) from 0, and the weight there when it is off that grid, in its place.
    /// Never rounded onto the grid.
    public var weights: [Double] {
        let grid = stride(from: 0, through: heaviest, by: step).map(\.self)
        guard let weight, !grid.contains(weight) else { return grid }
        return (grid + [weight]).sorted()
    }

    /// What it produces on its wheel. Reps: 0 to 50, with the reps there when they are past its end. Meters:
    /// counted from the distance there by its step, never rounded onto a grid, from the lowest such distance
    /// to `metersStepsAbove` steps past it (4A). A time is on two wheels (`minuteWheel`, `secondWheel`): none here.
    public var amounts: [Int] {
        switch produces {
        case .reps:
            let wheel = Array(Self.repsOnWheel)
            guard let amount, !wheel.contains(amount) else { return wheel }
            return (wheel + [amount]).sorted()
        case .meters:
            let step = Self.metersStep(from: anchor)
            let wheel = Array(stride(from: anchor % step, through: anchor + Self.metersStepsAbove * step, by: step))
            guard let amount, !wheel.contains(amount) else { return wheel }
            return (wheel + [amount]).sorted()
        case .seconds:
            return []
        }
    }

    /// The time's minutes, on their wheel. Set, the seconds stay.
    public var minutes: Int {
        get { (amount ?? 0) / 60 }
        set { amount = newValue * 60 + seconds }
    }

    /// The time's seconds past its minutes, on their wheel. Set, the minutes stay.
    public var seconds: Int {
        get { (amount ?? 0) % 60 }
        set { amount = minutes * 60 + newValue }
    }

    /// The minutes wheel: 0 to 59, with the minutes there when they are past its end.
    public var minuteWheel: [Int] {
        let wheel = Array(Self.minutesOnWheel)
        return wheel.contains(minutes) ? wheel : wheel + [minutes]
    }

    /// The seconds wheel: by the exercise's step (5 for a hold or a carry, 1 for other timed work), counted from
    /// the time there and never rounded onto a grid, so opening the editor never changes a recorded time
    /// (workout-notes, "Timed sets"): 0:52 by 5 is 2, 7, … 52, 57.
    public var secondWheel: [Int] {
        let wheel = Array(stride(from: anchor % 60 % secondsStep, to: 60, by: secondsStep))
        return wheel.contains(seconds) ? wheel : (wheel + [seconds]).sorted()
    }

    /// The meters wheel's step, by the size of the distance there (Ben's examples, 2026-12-01: 250 m by 50, 80 m
    /// by 10): under 100 m by 10, under 1000 m by 50, else by 100.
    public static func metersStep(from meters: Int) -> Int {
        switch meters {
        case ..<100: 10
        case ..<1000: 50
        default: 100
        }
    }

    /// A weight on the wheel, or one typed, as written: "162.5", "101.25".
    public func written(_ weight: Double) -> String { measures.typedWeight(weight) }

    /// The weight field: any weight under the table's 10,000 lb, in the setting's unit. What is not one is no
    /// weight.
    public mutating func type(weight text: String) {
        weightText = text
        weight = Double(text).flatMap { $0 >= 0 && measures.pounds(ofWeight: $0) < 10_000 ? $0 : nil }
    }

    /// The reps, meters or time field. What is not a number is none. A time is typed as digits, the last two its
    /// seconds: "130" is 1:30, as the demo reads them (APEX README: "In 123 the time is typed as digits").
    public mutating func type(amount text: String) {
        amountText = text
        switch produces {
        case .reps, .meters:
            let most = produces == .meters ? Self.mostMeters : Self.mostReps
            amount = Int(text).flatMap { (0..<most).contains($0) ? $0 : nil }
        case .seconds:
            amount = Int(text).map { $0 / 100 * 60 + $0 % 100 }.flatMap { (0..<Self.mostTime).contains($0) ? $0 : nil }
        }
    }

    private mutating func fillFields() {
        weightText = weight.map(written) ?? ""
        amountText =
            amount.map { amount in
                produces == .seconds ? String(amount / 60 * 100 + amount % 60) : String(amount)
            } ?? ""
    }

    /// The numbers it keeps in a set that held `values`: its weight and what it produces, the rest as they were.
    func applied(to values: SetValues) -> SetValues {
        var kept = values
        if takesWeight {
            // A weight left as it opened is the opened set's own, given whole to every set it keeps; one typed or
            // spun is held as typed (issue 262, 4).
            if measures.holding(weight, in: opened) == opened {
                kept.pounds = opened.pounds
                kept.kilograms = opened.kilograms
            } else {
                kept = measures.holding(weight, in: kept)
            }
        }
        switch produces {
        case .reps: kept.reps = amount
        case .meters: kept.meters = amount
        case .seconds: kept.seconds = amount
        }
        return kept
    }

    /// Whether ✓ keeps it in `row`: the set opened, and with Remaining sets every later one not logged.
    func keeps(_ row: LiveWorkout.Row) -> Bool {
        row.number == number || (scope == .remainingSets && row.number > number && !row.isLogged)
    }
}
