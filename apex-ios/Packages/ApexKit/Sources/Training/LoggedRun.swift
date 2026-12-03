import Core
import Foundation

/// A run Ben logged by hand on the Run tab (run-decisions; plan 2026-12-03-run-tab): the day he ran, how far, how
/// long, where, and what he felt. What he did, never what follows from it: its pace, its week and every trend are
/// worked out from it. Not a program's run (`ProgramRun`): the two only share a word.
public struct LoggedRun: Equatable, Sendable, Identifiable {
    /// Where he ran: the sheet's Outside · Treadmill (turn 21).
    public enum Place: String, CaseIterable, Sendable {
        case treadmill, outside
    }

    public let id: UUID
    /// The day he ran: a calendar day, as a run's first day is, never a moment (the design logs no time of day).
    public var day: Day
    /// How far, in meters whatever the Distance setting says (`Units`), as he typed it, never rounded.
    public var meters: Double
    /// How long, to the second.
    public var seconds: Int
    public var place: Place
    /// "Pickups or repeats in this run" (21a).
    public var hasIntervals: Bool
    /// 0 (none) to 10 (worst), the check-in's scale (`PainCheckIn.scale`); nil when not given.
    public var painDuring: Int?
    /// The pain the day after, for a run dated before the day it was logged; nil when not given.
    public var painAfter: Int?
    /// 6 to 10, the workout's RPE row; nil when not given.
    public var rpe: Int?
    /// What he wrote, never only spaces; nil with none.
    public var note: String?

    public init(
        id: UUID = UUID(),
        day: Day,
        meters: Double,
        seconds: Int,
        place: Place = .treadmill,
        hasIntervals: Bool = false,
        painDuring: Int? = nil,
        painAfter: Int? = nil,
        rpe: Int? = nil,
        note: String? = nil
    ) {
        self.id = id
        self.day = day
        self.meters = meters
        self.seconds = seconds
        self.place = place
        self.hasIntervals = hasIntervals
        self.painDuring = painDuring
        self.painAfter = painAfter
        self.rpe = rpe
        self.note = note
    }
}
