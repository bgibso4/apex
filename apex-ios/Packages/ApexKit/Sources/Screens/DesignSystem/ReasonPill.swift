import SwiftUI

/// A tonal pill that names a reason, or "Add reason" until one is, opening Apple's pick-one menu of `Reason`'s cases
/// in their order: the one picked ticked, and picked again it is cleared (the caller's `pick` decides). The skip
/// sheet's rows and Swap's sheet use it. Design: the live demo's skip and swap pills (design/export/app/live.dc.html:
/// 32 tall, 13 at its sides, 13/600, the text's colour at 8%, grey until a reason is picked).
struct ReasonPill<Reason: CaseIterable & Hashable>: View where Reason.AllCases: RandomAccessCollection {
    /// What the pill says.
    let label: String
    /// The reason picked; nil until one is.
    let picked: Reason?
    let title: (Reason) -> String
    let pick: (Reason) -> Void

    /// Instance constants: a generic type cannot hold static ones.
    private let height: CGFloat = 32
    private let inset: CGFloat = 13

    var body: some View {
        // Apple's own menu, never a drawn one (APEX README, Forms and editing).
        Menu {
            ForEach(Array(Reason.allCases), id: \.self) { reason in
                Button {
                    pick(reason)
                } label: {
                    if picked == reason {
                        Label(title(reason), systemImage: "checkmark")
                    } else {
                        Text(title(reason))
                    }
                }
            }
        } label: {
            Text(label)
                .font(Tokens.Typography.value)
                .foregroundStyle(picked == nil ? Tokens.Color.textSecondary : Tokens.Color.text)
                .padding(.horizontal, inset)
                .frame(height: height)
                // The demo's 8%, not the README's tonal 6% (Ben, 2026-12-03: decisions page, card 11).
                .background(Tokens.Color.reasonFill, in: .capsule)
        }
        // In the demo's order whichever way the menu opens: the skip sheet's rows sit low, where it opens upward.
        .menuOrder(.fixed)
    }
}
