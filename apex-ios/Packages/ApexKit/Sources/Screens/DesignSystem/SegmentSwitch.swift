import SwiftUI

/// A switch between the halves of a screen: a capsule track, the chosen segment lit.
/// Design: APEX README, Program overview ("a Weeks | Progression switch"). The measurements and the lit fill are
/// the preview demo's (design/export/app/preview.dc.html).
struct SegmentSwitch<Value: Hashable>: View {
    let segments: [(title: String, value: Value)]
    @Binding var selection: Value
    /// A segment's height: the preview demo's 30, unless the screen's own demo draws another.
    var segmentHeight: CGFloat = 30
    /// The picked segment's fill: Progress's chips take the demo's 13% (Ben, 2026-12-03: decisions page, card 26).
    var lit = Tokens.Color.segmentLit

    /// An instance constant: a generic type cannot hold a static one.
    private let trackInset: CGFloat = 3

    var body: some View {
        HStack(spacing: 0) {
            ForEach(segments, id: \.value) { segment in
                let isChosen = segment.value == selection
                Button {
                    selection = segment.value
                } label: {
                    Text(segment.title)
                        .font(Tokens.Typography.value)
                        .foregroundStyle(isChosen ? Tokens.Color.text : Tokens.Color.textSecondary)
                        .frame(maxWidth: .infinity, minHeight: segmentHeight)
                        .background {
                            if isChosen {
                                Capsule().fill(lit)
                            }
                        }
                        .contentShape(.capsule)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(trackInset)
        .background(Tokens.Color.tonalFill, in: .capsule)
    }
}
