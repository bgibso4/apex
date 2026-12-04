import Core
import SwiftUI

/// A pushed screen's page: it opens on its small title in the bar, its content the content-top below, and pulling
/// down brings in the large title above the content as the small one fades out (`TitleReveal`). Scrolled to its
/// end, the content stops a section's gap above what is pinned under the page: the tab bar, or a bar a screen
/// insets (Ben, 2026-11-30: design/README.md, "Decided by Ben").
/// Design: APEX README, "Pushed screens" (Header Audit Demo, H1), "Content top" and "Large titles" ("Content scrolls
/// under a soft blurred edge, no hard bar line"). The measurements are the demos'
/// (design/export/app/preview.dc.html, `data-h1big` and the script at its foot).
struct PushedPage<Content: View>: View {
    let title: String
    /// The line under the large title, which goes with it ("Quads · Glutes · Barbell": exercise turn 48a). Nil on
    /// most pages.
    var subtitle: String?
    /// The small title takes two lines, centred, then … (Exercise detail's, the exercise demo's). Off on every other
    /// page, whose small title is one line high.
    var wrapsSmallTitle = false
    /// The line under the small title ("Archived Nov 11": Exercise detail's). Nil on most pages.
    var barLine: String?
    @ViewBuilder let content: Content

    @State private var position = ScrollPosition()
    /// How far the page is scrolled where it rests: the large title's height in the layout.
    @State private var rest = 0.0
    /// Where a page that opens at a part of itself rests instead (`restsThePageHere`): that part's top, a content-top
    /// under the bar. Nil on every other page, which rests at `rest`.
    @State private var target: Double?
    @State private var reveal = TitleReveal(scrolled: 0, rest: 0)
    /// Whether the page has been moved yet: by a finger, or by a tap on the status bar. Until it has, the page is
    /// kept at rest.
    @State private var isMoved = false
    /// Whether the bar shows its soft edge (`BarEdge`).
    @State private var showsEdge = false

    /// Instance constants: a generic type cannot hold static ones.
    private let barToTitle: CGFloat = 11
    /// The demo's 9 pt under the title and its page's 8 pt gap.
    private let titleToContent: CGFloat = 17
    /// The exercise demo's subtitle: 3 under the title's 9 (`margin:-6px 0 0`).
    private let titleToSubtitle: CGFloat = 3
    /// The small title: "at most two lines, then …".
    private let smallTitleLines = 2

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: titleToSubtitle) {
                    Text(title)
                        .font(Tokens.Typography.tabTitle)
                        .foregroundStyle(Tokens.Color.text)
                    if let subtitle {
                        Text(subtitle)
                            .font(Tokens.Typography.value)
                            .foregroundStyle(Tokens.Color.textSecondary)
                    }
                }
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
                        .padding(.bottom, Tokens.Spacing.sectionGap)
                        .environment(\.pageRest, PageRest { top in target = top - Tokens.Spacing.contentTop })
                }
            }
            .coordinateSpace(.named(PageRest.space))
        }
        .scrollPosition($position)
        .onScrollGeometryChange(for: ScrollGeometry.self) { geometry in
            geometry
        } action: { _, geometry in
            follow(geometry)
        }
        // A title that is measured after the scroll view last reported would otherwise wait for its next report.
        .onChange(of: rest) {
            if !isMoved { position.scrollTo(y: target ?? rest) }
        }
        .onChange(of: target) {
            if !isMoved, let target { position.scrollTo(y: target) }
        }
        // Any phase but idle: a finger down, before it has moved the page, and the scroll to the top that a tap
        // on the status bar starts. Putting the page at rest is not animated and has no phase of its own.
        .onScrollPhaseChange { _, phase in
            if phase != .idle { isMoved = true }
        }
        // Left to itself the bar drew a hard line here; soft blurs what scrolls under. The page rests scrolled, so
        // the system would draw the edge at rest, over the top card's top edge: it is hidden until content is under.
        .scrollEdgeEffectStyle(.soft, for: .top)
        .scrollEdgeEffectHidden(!showsEdge, for: .top)
        // The keyboard's bar, on the keys while a field on the page types: the page scrolls to its top.
        .keyboardBarHost()
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 0) {
                    Text(title)
                        .font(Tokens.Typography.screenTitle)
                        .foregroundStyle(Tokens.Color.text)
                        .lineLimit(smallTitleLines)
                        .multilineTextAlignment(.center)
                        // The bar offers one line's height: Exercise detail's long name takes its second (46a, 47a).
                        // Only it asks, so no other page's bar title moves.
                        .fixedSize(horizontal: false, vertical: wrapsSmallTitle)
                    if let barLine {
                        Text(barLine)
                            .font(Tokens.Typography.helper)
                            .foregroundStyle(Tokens.Color.textSecondary)
                    }
                }
                .opacity(reveal.small)
            }
        }
    }

    /// Shows the titles for where the page is. A page that has not been moved is put back at rest instead, and its
    /// titles are drawn as at rest whatever the scroll view has reported so far.
    ///
    /// A page opens at rest, the large title just out of sight. A scroll view cannot be told where to start
    /// (iOS 27.0: neither a starting `ScrollPosition` nor `scrollPosition(id:)` is honoured), and a request made
    /// while it arrives may be lost: its size and its insets come in several steps, in an order that differs
    /// between a launch, a push and a picture, and one of them takes the page back to its top. So every report is
    /// answered. The reports cannot be counted on either: when several come in one frame the last may never be
    /// delivered, which is why the titles do not wait for one that says the page has reached rest.
    private func follow(_ geometry: ScrollGeometry) {
        let scrolled = geometry.contentOffset.y + geometry.contentInsets.top
        guard isMoved else {
            let held = held(in: geometry)
            if abs(scrolled - held) > BarEdge.restTolerance {
                position.scrollTo(y: held)
            }
            // Held at a part of itself, content is under the bar from the start: the edge shows, as on a page moved
            // there. A page at rest shows none, as before.
            if target != nil, BarEdge.shows(scrolled: held, rest: rest) != showsEdge {
                showsEdge.toggle()
            }
            return
        }
        let shown = TitleReveal(scrolled: scrolled, rest: rest)
        if shown != reveal {
            reveal = shown
        }
        let edge = BarEdge.shows(scrolled: scrolled, rest: rest)
        if edge != showsEdge {
            showsEdge = edge
        }
    }

    /// Where a page not yet moved is held: at rest, or at its target, no further than its content's end lets it
    /// scroll (a part near the end cannot reach the top).
    private func held(in geometry: ScrollGeometry) -> Double {
        guard let target else { return rest }
        let insets = geometry.contentInsets.top + geometry.contentInsets.bottom
        let end = geometry.contentSize.height + insets - geometry.containerSize.height
        return max(rest, min(target, end))
    }
}

/// How a part of a pushed page tells the page to open at it: its top, in the page's content.
struct PageRest {
    /// The page's content, which a part's top is measured in.
    static let space = "PushedPage.content"
    let report: @MainActor (Double) -> Void
}

extension EnvironmentValues {
    @Entry var pageRest: PageRest?
}

extension View {
    /// The pushed page opens with this view at its top, a content-top under the bar, where it would rest on its
    /// first card ("already scrolled to the exercise. No highlight on arrival: position is the cue": APEX README,
    /// Exercise detail). Only while `isOn`; a page with none marked rests as every page does.
    func restsThePageHere(_ isOn: Bool) -> some View {
        modifier(RestsThePageHere(isOn: isOn))
    }
}

private struct RestsThePageHere: ViewModifier {
    let isOn: Bool
    @Environment(\.pageRest) private var pageRest

    func body(content: Content) -> some View {
        if isOn, let pageRest {
            content.onGeometryChange(for: Double.self) { proxy in
                proxy.frame(in: .named(PageRest.space)).minY
            } action: { top in
                pageRest.report(top)
            }
        } else {
            content
        }
    }
}
