import SwiftUI

/// A switch between the halves of a screen: a capsule track, the chosen segment lit.
/// Design: APEX README, Program overview ("a Weeks | Progression switch"). The measurements and the lit fill are
/// the preview demo's (design/export/app/preview.dc.html). The lit capsule slides to the segment tapped as the
/// labels' colours fade, over `motion.animation.segment-slide` (APEX README, "Motion", g1: "the thumb sliding to the
/// tapped side (250ms, no bounce) as the labels' colours fade").
struct SegmentSwitch<Value: Hashable>: View {
    let segments: [(title: String, value: Value)]
    @Binding var selection: Value
    /// A segment's height: the preview demo's 30 (`size.segment`), unless the screen's own demo draws another:
    /// `size.segment-compact` (28) for the chips and Settings' units, `SegmentSwitchMetric.tonalSegmentHeight` for the
    /// set editor.
    let segmentHeight: CGFloat
    /// The picked segment's fill: `segment-lit`, but the range chips' `chip-lit` (`RangeChips`).
    let lit: Color
    /// The segment a built-in's library picks, its title a step brighter while no segment is lit (the exercise form
    /// page, 2026-12-23: `.seg button.lib`, `text-soft`). With an optional `Value`, a selection of nil lights none.
    let suggested: Value?

    /// Disabled (the live workout's tabs in Edit sets, plan 2026-12-03-edit-sets): every title a step dimmer, as
    /// mock D draws them.
    @Environment(\.isEnabled) private var isEnabled

    /// One lit capsule, moved from segment to segment.
    @Namespace private var thumb

    /// The segment drawn lit: the selection, moved to through the switch's own animation. A caller sets the
    /// selection in a plain transaction or in its own animation (Progress's chips, `chart-range`), and an
    /// `.animation(_:value:)` on the track gave the capsule its slide only in the second: set plainly, it crossed over
    /// about twice as slowly (Exercise detail's chips, Ben on the phone, 2026-12-08; measured on the simulator).
    /// Moved here inside `withAnimation`, it slides the same wherever the switch is drawn, and the screen's own change
    /// with the selection keeps its own motion.
    @State private var shown: Value

    init(
        segments: [(title: String, value: Value)],
        selection: Binding<Value>,
        segmentHeight: CGFloat = Tokens.Size.segment,
        lit: Color = Tokens.Color.segmentLit,
        suggested: Value? = nil
    ) {
        self.segments = segments
        _selection = selection
        self.segmentHeight = segmentHeight
        self.lit = lit
        self.suggested = suggested
        _shown = State(initialValue: selection.wrappedValue)
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(segments, id: \.value) { segment in
                let isChosen = segment.value == shown
                Button {
                    selection = segment.value
                } label: {
                    Text(segment.title)
                        .font(Tokens.Typography.value)
                        .foregroundStyle(title(isChosen: isChosen, isSuggested: segment.value == suggested))
                        .frame(maxWidth: .infinity, minHeight: segmentHeight)
                        .background {
                            if isChosen {
                                Capsule().fill(lit).matchedGeometryEffect(id: "thumb", in: thumb)
                            }
                        }
                        .contentShape(.capsule)
                }
                .buttonStyle(.plain)
            }
        }
        .onChange(of: selection) { _, chosen in
            withAnimation(Tokens.Motion.segmentSlide) { shown = chosen }
        }
        .padding(SegmentSwitchMetric.trackInset)
        .background(Tokens.Color.tonalFill, in: .capsule)
    }

    private func title(isChosen: Bool, isSuggested: Bool) -> Color {
        if isSuggested, !isChosen, isEnabled, !segments.contains(where: { $0.value == shown }) {
            return Tokens.Color.textSoft
        }
        return switch (isChosen, isEnabled) {
        case (true, true): Tokens.Color.text
        case (true, false), (false, true): Tokens.Color.textSecondary
        case (false, false): Tokens.Color.textMuted
        }
    }
}

/// Outside `SegmentSwitch`: a generic type cannot hold static stored properties.
enum SegmentSwitchMetric {
    /// The track's inset around the lit capsule (the demos' `padding:3px`).
    static let trackInset: CGFloat = 3

    /// A segment's height for a switch drawn a tonal button's height tall, track and all (the set editor's
    /// `height:44px;padding:3px`).
    static let tonalSegmentHeight = Tokens.Size.buttonTonal - 2 * trackInset
}
