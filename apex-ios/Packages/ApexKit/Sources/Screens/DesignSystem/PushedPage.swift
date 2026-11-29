import Core
import SwiftUI

/// A pushed screen's page: it opens on its small title in the bar, its content the content-top below, and pulling
/// down brings in the large title above the content as the small one fades out (`TitleReveal`).
/// Design: APEX README, "Pushed screens" (Header Audit Demo, H1), "Content top" and "Large titles" ("Content scrolls
/// under a soft blurred edge, no hard bar line"). The measurements are the demos'
/// (design/export/app/preview.dc.html, `data-h1big` and the script at its foot).
struct PushedPage<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    @State private var position = ScrollPosition()
    /// How far the page is scrolled where it rests: the large title's height in the layout.
    @State private var rest = 0.0
    @State private var reveal = TitleReveal(scrolled: 0, rest: 0)
    /// Whether a finger has moved the page yet. Until one has, the page is kept at rest.
    @State private var isTouched = false

    /// Instance constants: a generic type cannot hold static ones.
    private let barToTitle: CGFloat = 11
    /// The demo's 9 pt under the title and its page's 8 pt gap.
    private let titleToContent: CGFloat = 17
    /// The small title: "at most two lines, then …".
    private let smallTitleLines = 2
    /// A page this near its rest is at rest: a scroll view reports where it is to a fraction of a pixel.
    private let restTolerance = 0.5

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(Tokens.Typography.tabTitle)
                    .foregroundStyle(Tokens.Color.text)
                    .opacity(reveal.large)
                    .padding(.top, barToTitle)
                    // The content keeps its content-top at rest, so the title ends that much inside it.
                    .padding(.bottom, titleToContent - Tokens.Spacing.contentTop)
                    .padding(.horizontal, Tokens.Spacing.screenPadding)
                    .onGeometryChange(for: Double.self) { proxy in
                        proxy.size.height
                    } action: { height in
                        rest = height
                    }
                ZStack(alignment: .top) {
                    // The page can rest on its content only when the content fills the screen under the title.
                    Color.clear.containerRelativeFrame(.vertical)
                    content
                        .padding(.top, Tokens.Spacing.contentTop)
                }
            }
        }
        .scrollPosition($position)
        .onScrollGeometryChange(for: ScrollGeometry.self) { geometry in
            geometry
        } action: { _, geometry in
            follow(geometry)
        }
        .onScrollPhaseChange { _, phase in
            if phase == .interacting { isTouched = true }
        }
        // Left to itself the bar drew a hard line here; soft shows nothing at rest and blurs what scrolls under.
        .scrollEdgeEffectStyle(.soft, for: .top)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(title)
                    .font(Tokens.Typography.screenTitle)
                    .foregroundStyle(Tokens.Color.text)
                    .lineLimit(smallTitleLines)
                    .multilineTextAlignment(.center)
                    .opacity(reveal.small)
            }
        }
    }

    /// Shows the titles for where the page is, and puts a page no finger has moved back at rest.
    ///
    /// A page opens at rest, the large title just out of sight. A scroll view cannot be told where to start
    /// (iOS 27.0: a starting `ScrollPosition` is not honoured), and one request made when the title is measured
    /// is lost whenever the scroll view has not finished arriving: its size and its insets come in several
    /// steps, in an order that differs between a launch, a push and a picture. So every step is answered.
    private func follow(_ geometry: ScrollGeometry) {
        let scrolled = geometry.contentOffset.y + geometry.contentInsets.top
        let shown = TitleReveal(scrolled: scrolled, rest: rest)
        if shown != reveal {
            reveal = shown
        }
        if !isTouched, abs(scrolled - rest) > restTolerance {
            position.scrollTo(y: rest)
        }
    }
}
