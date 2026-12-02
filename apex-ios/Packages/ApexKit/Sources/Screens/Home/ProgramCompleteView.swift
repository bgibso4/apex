import ScreenModels
import SwiftUI

/// Above Up next once the run is past its last week: the earned card, the same moss for every finish, with
/// "✓ Program complete", the program's name, how long it ran and when, the program as a bar per week filled by the
/// share of its sessions done, and Adherence · PRs · Best streak. Its tap opens the Program summary (segment 15),
/// not built: it is no button until then. Design: Home Explorations 13f, 14 (the owner's call), 15a, 17a and 19b.
struct ProgramCompleteView: View {
    let card: ProgramComplete

    var body: some View {
        EarnedCard(eyebrow: card.eyebrow, title: card.name, size: .program, line: card.ran, stats: card.stats) {
            BlockBars(blocks: card.blocks)
        }
    }
}
