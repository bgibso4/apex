import ScreenModels
import SwiftUI

/// The range chips, Program · 6M · 1Y · All (`ProgressChip`): one control wherever a range is picked (Progress,
/// Exercise detail, Run trends), so it is drawn the same everywhere. Their demos' chips are 28 tall
/// (`size.segment-compact`, J11) and the picked one is lit at the demo's 13% (`chip-lit`: Ben, 2026-12-03, decisions
/// page card 26; one highlight for every range chip, Ben, 2026-12-08).
struct RangeChips: View {
    /// The screen's own binding: it sets the chip in whatever motion its charts take.
    let selection: Binding<ProgressChip>

    var body: some View {
        SegmentSwitch(
            segments: ProgressChip.allCases.map { ($0.title, $0) },
            selection: selection,
            segmentHeight: Tokens.Size.segmentCompact,
            lit: Tokens.Color.chipLit
        )
    }
}
