import SwiftUI

/// A section's label over its card, with a note at its right where the section has one.
/// Design: APEX README, Type ("section labels too, on every screen; a note at the right of a section label is
/// uppercase in the same style"). The inset is the demos' (`margin: 0 2px` on every label).
struct SectionLabel: View {
    let text: String
    var note: String?

    /// A label sits this far in from its card's edge.
    private static let inset: CGFloat = 2

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Tokens.Spacing.sectionLabelGap) {
            Eyebrow(text: text)
            Spacer(minLength: 0)
            if let note {
                // A note that changes (Training's "12 weeks · by month" with a chip, a period's dates with an arrow):
                // the new words fade in, never over the old.
                Eyebrow(text: note)
                    .fadesIn(on: note)
            }
        }
        .padding(.horizontal, Self.inset)
    }
}
