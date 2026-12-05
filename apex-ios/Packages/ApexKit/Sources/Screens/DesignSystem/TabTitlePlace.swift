/// Where a `TabPage`'s large title row sits at rest.
enum TabTitlePlace {
    /// A tab's: the row 50 pt under the status bar, under the bar's row of buttons, as the demos draw every tab
    /// (Home's wordmark, the Workout tab's title).
    case underBar
    /// At the bar's top, right under the status bar: a page whose bar holds nothing, so the large title takes the
    /// bar's row until it scrolls away and the small one comes in over it. Workout complete's: the live demo lays the
    /// small title's 44 pt row over the page's top, and the page's title row starts 4 pt under the status bar
    /// (design/export/app/live.dc.html, `stepSum`; the design consistency pass, follow-up J2).
    case barTop
}
