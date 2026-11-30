import SwiftUI
import UIKit

/// Something that arrives once. Its content is told it has not arrived until it first appears and that it has from
/// then on, so what animates on that change plays once a visit: when its screen is pushed, and not again when the
/// screen is come back to.
///
/// With the app's animations off it has arrived from the start. That is how a picture stays still: SwiftUI's own
/// animations run whatever UIKit's switch says, so an arrival would be caught mid-way, and `-UITest` turns that
/// switch off for every picture and journey (AGENTS.md, "Launch flags").
struct Arrives<Content: View>: View {
    @ViewBuilder let content: (_ hasArrived: Bool) -> Content

    @State private var hasArrived = !UIView.areAnimationsEnabled

    var body: some View {
        content(hasArrived)
            .onAppear { hasArrived = true }
    }
}

extension EnvironmentValues {
    /// How long after its screen arrives a chart in this view starts to grow: what holds it may arrive first.
    @Entry var arrivalDelay: TimeInterval = 0
}
