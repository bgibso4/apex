import Core
import Foundation
import Training

/// A card under Calendar's month for the day picked (calendar-decisions, the Locked table: "Single day" 1a as
/// amended by 12b, "Missed day" 6a, "Moved sessions" 10a, "Multiple sessions per day" 13b, "Rest days"). A done
/// day has a card for each workout done that date, in the order done; any other day one card, its plan or its rest.
public nonisolated struct CalendarDayCard: Equatable, Sendable {
    /// "Thu, Aug 13 · Week 2 · Hypertrophy", "Today · Thu, Aug 20", "Sun, Jul 5 · Pillars Hypertrophy" (an
    /// earlier program's day); "Same day" for a day's second workout.
    public let eyebrow: String
    /// The session's name, or "Rest day".
    public let title: String
    /// Done on another day than its run planned it: the grey Moved tag beside the name.
    public let isMoved: Bool
    /// "58 min · 17 of 18 sets · 2 PRs", led by its time on a day of two ("6:10 AM · …"); "6 exercises" planned;
    /// "Not logged" missed. Nil on a rest day. No session's length is said ahead of it (Ben, issue 138).
    public let line: String?
    /// The day's runs, one line each, after the line ("Run · 3.1 mi · 28 min", Calendar Demo `:66`, `:71`): on a
    /// done day its first workout's card (`CardioFold`), on any other day its one card.
    public let cardio: [CardioLine]
    /// The day's Recovery · Sleep · Strain, as Session detail's That day says them: on a done card and today's
    /// only (Locked "Rest days": none on a rest day). Nil with no source or nothing that day.
    public let recovery: SessionDetailPage.ThatDay?
    /// What a tap on the card opens: nil for a missed day and a rest day, which have no press (Task 6, 10c).
    let target: Target?

    /// Whether the card is a button.
    public var opens: Bool { target != nil }

    /// A done card opens its workout's Session detail; today's and an upcoming card the preview of the session
    /// the run puts on `day` (calendar-decisions 8a).
    enum Target: Equatable, Sendable {
        case workout(UUID)
        case session(RunSession, day: Day)
    }

    /// The card of `entry`, done that day: `showsTime` on a day of more than one.
    init(
        done entry: HistoryEntry,
        eyebrow: String,
        showsTime: Bool,
        cardio: [CardioLine],
        recovery: SessionDetailPage.ThatDay?
    ) {
        let summary = entry.summary
        let parts = [
            showsTime ? entry.record.timeOfDayAsWritten : nil,
            "\(summary.minutes) min", summary.setsLine, summary.recordsLine,
        ]
        self.init(
            eyebrow: eyebrow,
            title: entry.session.name,
            isMoved: entry.isMoved,
            line: parts.compactMap(\.self).joined(separator: " · "),
            cardio: cardio,
            recovery: recovery,
            target: entry.record.id.map(Target.workout)
        )
    }

    init(
        eyebrow: String,
        title: String,
        isMoved: Bool = false,
        line: String?,
        cardio: [CardioLine] = [],
        recovery: SessionDetailPage.ThatDay?,
        target: Target? = nil
    ) {
        self.eyebrow = eyebrow
        self.title = title
        self.isMoved = isMoved
        self.line = line
        self.cardio = cardio
        self.recovery = recovery
        self.target = target
    }
}
