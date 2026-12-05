import SwiftUI

/// A sheet's ••• at the top right (`SheetPage`'s trailing button): Apple's menu, drawn as the close button is, with
/// its glass on its label. That glass is not interactive. An interactive glass put around a menu wraps the menu's own
/// button in the glass's interaction view, whose stretch pan takes part in every touch on it; on Ben's phone (iOS
/// 27.2) the ••• then did nothing (issue 377), while the toolbar's ••• menus, whose glass is the system's, open. The
/// menu's own press and its opening out of the button are the tap's feedback.
/// Design: design/export/app/run.dc.html, `ddOpen`.
struct SheetMenu<Items: View>: View {
    let items: Items

    init(@ViewBuilder items: () -> Items) {
        self.items = items()
    }

    var body: some View {
        Menu {
            items
        } label: {
            Label("More", systemImage: "ellipsis")
                .sheetHeaderIcon()
                .glassEffect(.regular, in: .circle)
        }
    }
}
