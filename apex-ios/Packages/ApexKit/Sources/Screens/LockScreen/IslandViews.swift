import ScreenModels
import SwiftUI

/// The Dynamic Island's left: the APEX mark, not the word, as the space is small (issue 153).
public struct IslandMark: View {
    /// The page: `.island .mk { font-size: 11px }`, the mark drawn at that height.
    private static let height: CGFloat = 11

    public init() {}

    public var body: some View {
        LogoMark(height: Self.height)
    }
}

/// The Dynamic Island's right, and its minimal form: the card's big place at the island's size, the countdown
/// while a rest runs (issue 153: "APEX and the countdown").
public struct IslandNumber: View {
    private let face: CardFace
    private let clock: ClockDrawing

    /// The phone's: as the card's own (`WorkoutCardView(glance:restIsOver:)`).
    public init(glance: WorkoutGlance, restIsOver: Bool) {
        face = glance.face(restIsOver: restIsOver)
        clock = .live
    }

    /// At one moment: what a picture draws.
    public init(glance: WorkoutGlance, at moment: Date) {
        face = glance.face(at: moment)
        clock = .frozen(moment: moment)
    }

    public var body: some View {
        CardNumber(face: face, clock: clock, font: Tokens.Typography.screenTitle)
            .lineLimit(1)
    }
}

/// The colours the system draws behind the card: the app's card.
public enum WorkoutCardLook {
    public static var background: Color { Tokens.Color.cardBase }
    public static var tint: Color { Tokens.Color.accent }
}
