/// One week of a program, as a bar in its block.
public nonisolated struct WeekBar: Equatable, Sendable {
    public enum Fill: Equatable, Sendable {
        /// A week of the active program: behind it, the one it is in, or ahead.
        case done, current, upcoming
        /// The week a paused run stands in, on the bars alone: grey, not the accent (APEX README, Program actions:
        /// "the current week’s bar is grey"). A list still calls that week the current one.
        case paused
        /// A week of a program that is not active: no progress to show.
        case plain
        /// A week of a run that has ended, filled from its foot by the share of its sessions done, from 0 to 1
        /// (`RunProgress.share(ofWeek:endingOn:)`; the Home demo's ended card: `doneCol`, `done / planned`).
        case logged(share: Double)
    }

    /// The week's number in its program, from 1.
    public let week: Int
    /// A deload week is drawn at half height.
    public let isDeload: Bool
    public let fill: Fill
}
