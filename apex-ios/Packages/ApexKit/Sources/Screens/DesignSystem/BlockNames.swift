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
    /// How the names look and stand under their blocks.
    var look = Look.standard

    /// The app's eyebrow at the start of its block (the Library demo), or Home Explorations 15a's under its pills:
    /// 9 pt in the faint grey, centred under its block (`text-align:center`). Nonisolated: the layout reads it.
    nonisolated enum Look {
        case standard
        case pills

        /// Where a name stands under its block: at its start, or on its middle.
        var isCentered: Bool { self == .pills }
    }

    var body: some View {
        ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
            ForEach(Array(block.names.enumerated()), id: \.offset) { _, name in
                // Never narrower than its text, and clipped to the width it is offered: offered no width, a form
                // draws nothing. That is how the layout leaves out the forms that are not drawn.
                eyebrow(name)
                    .fixedSize()
                    .frame(minWidth: 0)
                    .clipped()
            }
        }
    }

    private func eyebrow(_ name: String) -> Eyebrow {
        switch look {
        case .standard: Eyebrow(text: name)
        case .pills: Eyebrow(text: name, color: Tokens.Color.textFaint, size: .earnedBlockName)
        }
    }

    /// Places the names of one row: `names` are this view's subviews, `forms` how many each block has, `row` the
    /// row they are under, `origin` the leading end of the line the names stand on, at its top, and `look`
    /// where each stands. The form `row` chooses for a block starts under the block's first bar (or stands on the
    /// block's middle) and is offered the block's width; every other form is offered none.
    nonisolated static func place(
        _ names: LayoutSubviews, forms: [Int], under row: BarGroups, at origin: CGPoint, look: Look = .standard
    ) {
        var rest = names
        let blocks = forms.map { count in
            defer { rest = rest.dropFirst(count) }
            return rest.prefix(count)
        }
        let drawn = row.names(widths: blocks.map { $0.map { Double($0.sizeThatFits(.unspecified).width) } })
        for (block, (group, drawn)) in zip(blocks, zip(row.groups, drawn)) {
            for (form, name) in block.enumerated() {
                name.place(
                    at: CGPoint(x: origin.x + group.leading + (look.isCentered ? group.width / 2 : 0), y: origin.y),
                    anchor: look.isCentered ? .top : .topLeading,
                    proposal: ProposedViewSize(width: form == drawn ? group.width : 0, height: nil)
                )
            }
        }
    }
}
