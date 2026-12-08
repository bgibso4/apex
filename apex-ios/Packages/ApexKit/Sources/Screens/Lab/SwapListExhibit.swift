#if DEBUG
    import ScreenModels
    import SwiftUI

    /// The lab's Swap list switch (Ben, 2026-12-07: "might actually want to check the cards like we had before for
    /// everything"): Flat rows, as main draws Swap's Suggested and list, or Cards, as Swap drew them before #396
    /// (`SwapListStyle`). Kept on the phone, so the real Swap sheet in a real workout draws what it says until it is
    /// switched back. A trial until Ben picks; the loser is then removed.
    public struct SwapListExhibit: View {
        @AppStorage(SwapListSetting.key) private var style = SwapListStyle.standard

        public init() {}

        public var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                    SectionLabel(text: "Swap's list")
                    SegmentSwitch(segments: SwapListStyle.allCases.map { ($0.title, $0) }, selection: $style)
                    Text(
                        "Suggested and every exercise under it, drawn one way. Open Swap on a card in a workout, "
                            + "or Sheets › Swap here in the lab. It stays as set until you switch it back."
                    )
                    .font(Tokens.Typography.value)
                    .foregroundStyle(Tokens.Color.textSecondary)
                }
                .padding(.horizontal, Tokens.Spacing.screenPadding)
                .padding(.top, Tokens.Spacing.contentTop)
            }
            .background { ScreenField() }
            .navigationTitle(LabExhibit.swapList.title)
            .navigationBarTitleDisplayMode(.inline)
        }
    }
#endif
