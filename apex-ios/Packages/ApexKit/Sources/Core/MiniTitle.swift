/// Whether the live workout's bar shows its mini title, the session's name fitted between its buttons, and the
/// progress bar under it: both come in once the page has scrolled past a point, and go when it is back above it.
/// Not a scroll-linked fade, as a tab's (`TabTitleReveal`) is: the demo's bar fades them in and out over a set time
/// once the point is crossed. Design: `Workout Session Demo`, header "large title · fit mini title", its default
/// (`onScroll`, `scrollTop > 56`, in design/export/app/live.dc.html); Ben, 2026-12-01: "the workout name and the
/// progress bar move into the small header when you scroll".
public enum MiniTitle {
    /// How far the page scrolls before the bar shows them: the demo's.
    public static let after = 56.0

    /// - Parameter scrolled: how far the page is scrolled from where it rests; negative when it is pulled down.
    public static func shows(scrolled: Double) -> Bool {
        scrolled > after
    }
}
