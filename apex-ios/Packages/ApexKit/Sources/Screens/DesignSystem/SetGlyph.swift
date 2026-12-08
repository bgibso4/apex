import SwiftUI

/// ▶ and ■ in a timed set's control: one drawing for every timed set (the live demo's `svg`s, each on a 24 grid:
/// play `M7 4v16l14-8z` in an 11 px box, stop a 16 px square at 4,4 with radius 2.5 in a 10 px box, both filled).
/// The marks span about two thirds of their box, so ▶ is about 7 pt tall: SF Symbols' `play.fill` fills its frame
/// and drew it nearly twice that, and bolder. Coloured by the foreground style.
struct SetGlyph: View {
    enum Kind {
        case play, stop
    }

    let kind: Kind

    private nonisolated enum Metric {
        static let grid: CGFloat = 24
        /// The demo's `margin-left: 1px` on the play's span, centred in its ring: half of it shows.
        static let playNudge: CGFloat = 0.5
    }

    var body: some View {
        switch kind {
        case .play:
            Play()
                .frame(width: Tokens.Size.setPlay, height: Tokens.Size.setPlay)
                .offset(x: Metric.playNudge)
        case .stop:
            Stop()
                .frame(width: Tokens.Size.setStop, height: Tokens.Size.setStop)
        }
    }

    /// The demo's 24 grid, scaled to the frame.
    private nonisolated static func grid(in rect: CGRect) -> CGAffineTransform {
        CGAffineTransform(scaleX: rect.width / Metric.grid, y: rect.height / Metric.grid)
            .concatenating(CGAffineTransform(translationX: rect.minX, y: rect.minY))
    }

    /// `M7 4v16l14-8z`.
    private nonisolated struct Play: Shape {
        func path(in rect: CGRect) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: 7, y: 4))
            path.addLine(to: CGPoint(x: 7, y: 20))
            path.addLine(to: CGPoint(x: 21, y: 12))
            path.closeSubpath()
            return path.applying(SetGlyph.grid(in: rect))
        }
    }

    /// `<rect x="4" y="4" width="16" height="16" rx="2.5"/>`.
    private nonisolated struct Stop: Shape {
        func path(in rect: CGRect) -> Path {
            Path(roundedRect: CGRect(x: 4, y: 4, width: 16, height: 16), cornerRadius: 2.5, style: .circular)
                .applying(SetGlyph.grid(in: rect))
        }
    }
}
