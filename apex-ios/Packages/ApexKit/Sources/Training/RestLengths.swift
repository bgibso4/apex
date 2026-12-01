/// How long the rest after a set is, in seconds, by the kind of exercise it was: part of a program, as its sets
/// and reps are (Ben, 2026-12-01, `docs/specs/2026-11-30-live-workout-decisions.md` 11: "main lift 3:00 ·
/// accessory 2:00 · after a superset's round 1:00 · anything else 1:00"). Each exercise may have its own one day
/// (Edit exercise has no field for it yet).
public struct RestLengths: Equatable, Sendable {
    /// What a set was, for its rest.
    public enum Kind: Equatable, Sendable {
        case mainLift
        case accessory
        /// The last member of a superset's round. A member before it starts no rest: the next member opens.
        case round
        /// Anything else the program lists: power, conditioning, core and movement work.
        case other
    }

    public let mainLift: Int
    public let accessory: Int
    public let afterRound: Int
    public let other: Int

    public init(mainLift: Int, accessory: Int, afterRound: Int, other: Int) {
        self.mainLift = mainLift
        self.accessory = accessory
        self.afterRound = afterRound
        self.other = other
    }

    /// The numbers Ben gave his three programs.
    public static let byKind = Self(mainLift: 180, accessory: 120, afterRound: 60, other: 60)

    public func seconds(after kind: Kind) -> Int {
        switch kind {
        case .mainLift: mainLift
        case .accessory: accessory
        case .round: afterRound
        case .other: other
        }
    }
}
