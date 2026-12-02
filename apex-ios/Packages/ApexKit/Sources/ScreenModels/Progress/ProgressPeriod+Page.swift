import Core

nonisolated extension ProgressPeriod {
    /// Which of its chip's periods a page is, and what its arrows can do: Progress's pages and Exercise detail's,
    /// read the same way.
    struct Page {
        let period: ProgressPeriod
        /// 0 the latest: the index asked for, held to the pages there are.
        let index: Int
        /// An earlier page exists.
        let canGoBack: Bool
        let canGoForward: Bool

        /// Page `index` of `chip` over `history`, 0 the latest; an index past the last page is the last.
        init(_ index: Int, of chip: ProgressChip, in history: ProgressHistory) {
            let periods = ProgressPeriod.periods(
                of: chip, today: history.today, since: history.firstDay, runs: history.runs)
            let index = min(max(index, 0), periods.count - 1)
            period = periods[index]
            self.index = index
            canGoBack = index < periods.count - 1
            canGoForward = index > 0
        }
    }
}
