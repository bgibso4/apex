import SwiftUI

/// A program's focus, a quiet tag per area ("Hips", "Core", "Back"), wrapping when they do not fit: Ben's pick B
/// (docs/decisions/2026-12-04-focus-tags, mock t-b: `flex-wrap:wrap;gap:6px`). Programs' card and the preview's
/// top card draw it under the line; with no focus they draw nothing.
struct FocusTags: View {
    let tags: [String]

    /// The mock's gap between two tags.
    private static let spacing: CGFloat = 6

    var body: some View {
        FlowRows(spacing: Self.spacing) {
            ForEach(tags, id: \.self) { Tag(text: $0, isQuiet: true) }
        }
    }
}
