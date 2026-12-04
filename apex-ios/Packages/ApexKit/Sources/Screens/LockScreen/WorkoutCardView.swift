import AppIntents
import ScreenModels
import SwiftUI

/// The lock-screen card during a workout: layout 5, "1 and 2 together" (issue 153). The top row is the mark, the
/// session and the workout's clock. On the left the big place (`CardFace`) under its label; on the right the
/// exercise he is in, its next set and a dot per set; under them, Log set when the next set is a plain tick (layout
/// "5+"). Drawn from a glance alone: the phone shows it while the app
/// sleeps. The Live Activity draws it on the lock screen and in the island's expanded form; a picture draws it at
/// one moment.
/// Design: docs/decisions/2026-12-01-lock-screen/page.html, layout 5.
public struct WorkoutCardView: View {
    private let glance: WorkoutGlance
    private let face: CardFace
    private let clock: ClockDrawing
    /// The lock screen's card offers Log set; the island's expanded form does not (the page: "The Dynamic Island is
    /// unchanged").
    private let offersLog: Bool

    /// The page: `.row { gap: 10px }`, the second row `margin-top: 12px`, the set `margin-top: 2px`, the dots
    /// `margin-top: 8px`.
    private static let rowGap: CGFloat = 10
    private static let rowsApart: CGFloat = 12
    private static let setAbove: CGFloat = 2
    private static let dotsAbove: CGFloat = 8

    /// The card the phone draws: its clocks run by themselves, and the rest is over once the phone says the card
    /// is stale (its stale date is the rest's end).
    public init(glance: WorkoutGlance, restIsOver: Bool, offersLog: Bool) {
        self.glance = glance
        face = glance.face(restIsOver: restIsOver)
        clock = .live
        self.offersLog = offersLog
    }

    /// The card at one moment: what a picture draws.
    public init(glance: WorkoutGlance, at moment: Date) {
        self.glance = glance
        face = glance.face(at: moment)
        clock = .frozen(moment: moment)
        offersLog = true
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Self.rowsApart) {
            HStack(spacing: Self.rowGap) {
                Wordmark(place: .card)
                Text(glance.session)
                    .lineLimit(1)
                Spacer(minLength: 0)
                CardClockText(way: .countUp(since: glance.startedAt), clock: clock)
            }
            .font(Tokens.Typography.lockMeta)
            .foregroundStyle(Tokens.Color.textSecondary)
            HStack(alignment: .bottom, spacing: Self.rowGap) {
                VStack(alignment: .leading, spacing: 0) {
                    Eyebrow(text: face.label)
                    CardNumber(face: face, clock: clock, font: Tokens.Typography.lockNumeral)
                        .tracking(Tokens.Typography.lockNumeralTracking)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                if let exercise = glance.exercise {
                    VStack(alignment: .trailing, spacing: 0) {
                        Text(exercise.name)
                            .font(Tokens.Typography.screenTitle)
                            .foregroundStyle(Tokens.Color.text)
                        Text(exercise.words)
                            .font(Tokens.Typography.buttonSecondary)
                            .foregroundStyle(Tokens.Color.textSoft)
                            .padding(.top, Self.setAbove)
                        SetDots(dots: exercise.dots)
                            .padding(.top, Self.dotsAbove)
                    }
                    .lineLimit(1)
                }
            }
            if offersLog, let exercise = glance.exercise, let words = exercise.logButton {
                Button(intent: LogSetIntent(exercise, button: words)) {
                    Text(words)
                        .font(Tokens.Typography.button)
                        .foregroundStyle(Tokens.Color.text)
                        .lineLimit(1)
                        .padding(.vertical, Tokens.Spacing.cardLogPadding)
                        .frame(maxWidth: .infinity)
                        .background(Tokens.Color.cardLogFill, in: .capsule)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, Tokens.Spacing.cardPaddingVertical)
        .padding(.horizontal, Tokens.Spacing.cardPaddingHorizontal)
    }
}
