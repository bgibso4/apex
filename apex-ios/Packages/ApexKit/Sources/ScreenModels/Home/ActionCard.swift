import Core
import Training

/// A card with one thing to do now: what it is about, one line, the button that does it, and a quieter way under
/// that. Home's Today card on a workout day, its paused card, Up next and No Active Program are all this card.
/// Design: home-decisions turn 20 (20b, 20c: one primary per card, a secondary only under it); the Home demo
/// draws the four alike (design/export/app/home.dc.html).
public nonisolated struct ActionCard: Equatable, Sendable {
    public let eyebrow: String?
    public let title: String
    public let line: String?
    /// The card's button.
    public let primary: String
    /// The text action under the button. Nil when the card has none.
    public let secondary: String?

    package init(eyebrow: String?, title: String, line: String?, primary: String, secondary: String?) {
        self.eyebrow = eyebrow
        self.title = title
        self.line = line
        self.primary = primary
        self.secondary = secondary
    }
}

nonisolated extension ActionCard {
    /// The way to train with no program, under three of Home's cards (No Active Program, paused, Up next) and the
    /// Workout tab's: it starts a workout without a program (plan 2026-12-04-workout-without-a-program).
    private static let logWithoutProgram = "Log a workout without a program"

    /// Home with no program active (home-decisions 13d). `eyebrow` names the program that last ended and its day.
    public static func noProgram(eyebrow: String?) -> Self {
        Self(
            eyebrow: eyebrow,
            title: "No Active Program",
            line: "Pick one to get started on your goal.",
            primary: "Choose a program",
            secondary: logWithoutProgram
        )
    }

    /// Today on a day the run plans `sessions` on (home-decisions turns 2 and 20b: the workout's name is always
    /// the card's title). Two sessions on one day share the card, as they share a row of Change schedule's week.
    /// The line is how many exercises they list ("6 exercises"), and nothing for none; the demo's "about 55 min"
    /// is left out: no program states a session's length, and none is made up. Ben may want it back here
    /// (2026-11-30); it is open, on the roadmap.
    static func workout(_ sessions: [Program.Session], on today: Day) -> Self {
        Self(
            eyebrow: today.todayLine,
            title: SessionCard.title(of: sessions),
            line: SessionPlan.count(of: sessions),
            primary: "Start Workout",
            secondary: "Preview session"
        )
    }

    /// Home while the run is paused: the overview's paused card in Today's place, with the way to train without
    /// the program under its button (APEX README, Program actions).
    static func paused(_ card: PausedCard) -> Self {
        Self(
            eyebrow: card.eyebrow,
            title: card.title,
            line: card.line,
            primary: card.resume,
            secondary: logWithoutProgram
        )
    }

    /// The live workout without a program while nothing is in it (its mock 2a, empty state A): Add exercise opens
    /// the picker.
    public static let emptyWorkout = Self(
        eyebrow: nil,
        title: "No exercises yet",
        line: "Add them as you go. Each one starts from what you did last time.",
        primary: "Add exercise",
        secondary: nil
    )

    /// Home once the run is past its last week: the way to the next program (home-decisions 13f and 20c),
    /// and the way to train before he picks one (Ben, 2026-12-20; 20c draws the button alone).
    static let upNext = Self(
        eyebrow: "Up next",
        title: "Pick your next program",
        line: "Your history and PRs carry over.",
        primary: "Choose next program",
        secondary: logWithoutProgram
    )
}
