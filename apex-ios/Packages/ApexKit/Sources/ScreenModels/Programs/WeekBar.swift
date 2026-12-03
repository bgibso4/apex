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
        /// A week of a run drawn by what is done in it: filled from its foot by the share of its sessions done of
        /// those it plans, from 0 to 1 (`RunProgress.share(ofWeek:)`), in `ink`. Home's Program card, active or
        /// ended, and the celebration card (home-decisions 24a, Locked in turn 26: "bottom-up fill, moss done /
        /// blue current"; the Home demo's `done[i] / pl`). Ben, 2026-12-02: "a full bar is you completed all the
        /// workouts."
        case logged(share: Double, ink: Ink)
    }

    /// The colour a week's share done is drawn in: the Home demo's `col`.
    public enum Ink: Equatable, Sendable {
        /// Moss: every week but the one under way, and every week of a run that has ended.
        case earned
        /// The accent: the week the run is in.
        case underway
        /// Grey: the week a paused run stands in.
        case paused
    }

    /// The week's number in its program, from 1.
    public let week: Int
    /// A deload week is drawn at half height.
    public let isDeload: Bool
    public let fill: Fill
}
