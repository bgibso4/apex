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
    var segmentHeight = Tokens.Size.segment
    /// The picked segment's fill: Progress's chips take the demo's 13% (Ben, 2026-12-03: decisions page, card 26).
    var lit = Tokens.Color.segmentLit

    /// Disabled (the live workout's tabs in Edit sets, plan 2026-12-03-edit-sets): every title a step dimmer, as
    /// mock D draws them.
    @Environment(\.isEnabled) private var isEnabled

    /// One lit capsule, moved from segment to segment.
    @Namespace private var thumb

    var body: some View {
        HStack(spacing: 0) {
            ForEach(segments, id: \.value) { segment in
                let isChosen = segment.value == selection
                Button {
                    selection = segment.value
                } label: {
                    Text(segment.title)
                        .font(Tokens.Typography.value)
                        .foregroundStyle(title(isChosen: isChosen))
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
        // On the track alone, so a screen's own change with the selection keeps its own motion.
        .animation(Tokens.Motion.segmentSlide, value: selection)
        .padding(SegmentSwitchMetric.trackInset)
        .background(Tokens.Color.tonalFill, in: .capsule)
    }

    private func title(isChosen: Bool) -> Color {
        switch (isChosen, isEnabled) {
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
