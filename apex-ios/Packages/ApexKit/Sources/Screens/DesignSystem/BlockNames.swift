import Core
import ScreenModels
import SwiftUI

/// The blocks' names under a program drawn as its weeks (`BlockBars`, `BlockColumns`): every form of every block's
/// name, in block order, for a layout to place with `place(_:forms:under:at:)`. A block's name is drawn under its
/// own weeks, in full or in the short form its program states, or not at all: never cut, and never under another
/// block's weeks (Ben, 2026-11-30: design/README.md, "Decided by Ben").
///
/// The measuring is here, where a text has a width; which form is drawn is `Core.BarGroups`'s to say, where a Mac
/// test reaches it.
struct BlockNames: View {
    let blocks: [ProgramCard.Block]

    var body: some View {
        ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
            ForEach(Array(block.names.enumerated()), id: \.offset) { _, name in
                // Never narrower than its text, and clipped to the width it is offered: offered no width, a form
                // draws nothing. That is how the layout leaves out the forms that are not drawn.
                Eyebrow(text: name)
                    .fixedSize()
                    .frame(minWidth: 0, alignment: .leading)
                    .clipped()
            }
        }
    }

    /// Places the names of one row: `names` are this view's subviews, `forms` how many each block has, `row` the
    /// row they are under, and `origin` the leading end of the line the names stand on, at its top. The form
    /// `row` chooses for a block starts under the block's first bar and is offered the block's width; every other
    /// form is offered none.
    nonisolated static func place(_ names: LayoutSubviews, forms: [Int], under row: BarGroups, at origin: CGPoint) {
        var rest = names
        let blocks = forms.map { count in
            defer { rest = rest.dropFirst(count) }
            return rest.prefix(count)
        }
        let drawn = row.names(widths: blocks.map { $0.map { Double($0.sizeThatFits(.unspecified).width) } })
        for (block, (group, drawn)) in zip(blocks, zip(row.groups, drawn)) {
            for (form, name) in block.enumerated() {
                name.place(
                    at: CGPoint(x: origin.x + group.leading, y: origin.y),
                    anchor: .topLeading,
                    proposal: ProposedViewSize(width: form == drawn ? group.width : 0, height: nil)
                )
            }
        }
    }
}
