import ScreenModels
import SwiftUI

/// The tab's Recent runs, a hairline between each (run-decisions 9a), moving when a run is kept or deleted (Motion
/// Explorations turn 7, Locked). A run kept opens at its place over 450 ms, fading in after 160 ms, tinted blue that
/// fades after; the row it pushes past four fades, then folds (u3). A run deleted slides left as it fades (260 ms),
/// its gap closing over 420 ms, and the run under the four fades up into the last place (u4). Which row does what is
/// `RecentRunsMotion`'s; the timings are here.
/// Design: design/export/app/run.dc.html, `recentRows`: each row's `grid-template-rows`, `opacity`, `background` and
/// `transform` and their transitions; `border-top:1px solid #20232A` from the second row shown.
struct RecentRunRows: View {
    let rows: [RunRow]
    /// What the write that made `rows` did.
    let change: RunChange?
    let open: (UUID) -> Void

    /// The rows last drawn, and how they got there: kept so that a row leaving is drawn until it has gone.
    @State private var drawn: [RunRow]
    @State private var motion: RecentRunsMotion

    init(rows: [RunRow], change: RunChange?, open: @escaping (UUID) -> Void) {
        self.rows = rows
        self.change = change
        self.open = open
        _drawn = State(initialValue: rows)
        _motion = State(initialValue: RecentRunsMotion(from: rows, to: rows, change: nil))
    }

    var body: some View {
        // New rows are first drawn already moving from those drawn before: drawn at rest until `onChange` had run, a
        // row arriving would have appeared whole, and would not open.
        let items = drawn == rows ? motion.items : RecentRunsMotion(from: drawn, to: rows, change: change).items
        VStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                RecentRunRow(
                    item: item,
                    // A row leaving is no longer the one above.
                    hasHairline: items[..<index].contains { !$0.role.isLeaving },
                    open: open)
            }
        }
        .onChange(of: rows) {
            motion = RecentRunsMotion(from: drawn, to: rows, change: change)
            drawn = rows
        }
    }
}

/// One of Recent runs' rows, where its motion has it.
private struct RecentRunRow: View {
    let item: RecentRunsMotion.Item
    let hasHairline: Bool
    let open: (UUID) -> Void

    /// The row's width: a deleted row slides by a share of it (the demo's `translateX(-60%)`).
    @State private var width: CGFloat = 0

    var body: some View {
        // A row inserted (arriving, coming up) is drawn at its start, then moves once it has appeared.
        Arrives { hasArrived in
            let isIn = item.role == .staying || hasArrived && !item.role.isLeaving
            Reveal(shown: isIn ? 1 : 0) {
                VStack(spacing: 0) {
                    if hasHairline { Hairline() }
                    Button {
                        open(item.id)
                    } label: {
                        RunRowView(row: item.row).contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
                // Each animation is a Tokens.Motion value picked by the row's role (below), set on the transaction.
                .transaction {
                    $0.animation = tinting
                } body: { row in
                    row.background(Tokens.Color.runArrivalTint.opacity(item.role == .arriving && !hasArrived ? 1 : 0))
                }
                .transaction {
                    $0.animation = fading
                } body: { row in
                    row.opacity(isIn ? 1 : 0)
                }
                .animation(Tokens.Motion.runSlideOut) { row in
                    row.offset(x: item.role == .deleted ? -Tokens.Motion.Scale.runSlideOut * width : 0)
                }
                .onGeometryChange(for: CGFloat.self, of: \.size.width) { width = $0 }
            }
            .clipped()
            .transaction(value: isIn) { $0.animation = opening }
            .allowsHitTesting(!item.role.isLeaving)
        }
    }

    /// The row's place opening or closing.
    private var opening: Animation? {
        switch item.role {
        case .staying: nil
        case .arriving: Tokens.Motion.runOpen
        case .pushedOut: Tokens.Motion.runOpen.delay(Tokens.Motion.Duration.runFoldDelay)
        case .deleted, .comingUp: Tokens.Motion.runGapClose.delay(Tokens.Motion.Duration.runGapCloseDelay)
        }
    }

    /// The row fading in or out.
    private var fading: Animation? {
        switch item.role {
        case .staying: nil
        case .arriving: Tokens.Motion.runFadeIn.delay(Tokens.Motion.Duration.runFadeInDelay)
        case .pushedOut: Tokens.Motion.revealFadeOut
        case .deleted: Tokens.Motion.runSlideFade
        case .comingUp:
            Tokens.Motion.revealFadeIn.delay(
                Tokens.Motion.Duration.runGapCloseDelay + Tokens.Motion.Duration.revealFadeDelay)
        }
    }

    /// The blue of a run just kept, fading after it has opened.
    private var tinting: Animation? {
        item.role == .arriving ? Tokens.Motion.runTint.delay(Tokens.Motion.Duration.runTintDelay) : nil
    }
}

extension RecentRunsMotion.Role {
    /// A row on its way out: it is drawn until it has gone, and takes no tap.
    fileprivate var isLeaving: Bool { self == .pushedOut || self == .deleted }
}
