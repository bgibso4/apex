import Core
import Observation
import Training

/// Trends, pushed from the Run tab's trend tiles (plan 2026-12-03-run-tab, PR 3): the runs and the program runs read
/// when it opened, and which page of which chip, and the week a finger is on. A chip, an arrow or a drag reads
/// nothing.
@Observable public final class RunTrendsModel {
    /// 6M is the chip first shown, as Progress's.
    public private(set) var chip = ProgressChip.sixMonths
    /// What the range's label and the graphs slide in on, and from which side, as Progress's (motion u2).
    public private(set) var turns = PeriodTurns()
    /// The week a finger is on, 0 the first shown; nil shows the averages (8a).
    public private(set) var picked: Int?
    /// Which of the chip's pages, 0 the latest.
    private var index = 0

    private let runs: [LoggedRun]
    /// Program's pages: the program runs Progress reads, or the failure of that read.
    private let programRuns: Loaded<[ProgressRun]>
    private let today: Day
    private let measures: Measures

    init(runs: [LoggedRun], programRuns: Loaded<[ProgressRun]>, today: Day, measures: Measures) {
        self.runs = runs
        self.programRuns = programRuns
        self.today = today
        self.measures = measures
        // The first page: 6M's latest, no week picked.
        page = programRuns.map {
            RunTrendsPage(
                runs: runs,
                programRuns: $0,
                chip: .sixMonths,
                index: 0,
                picked: nil,
                today: today,
                measures: measures)
        }
    }

    /// The page shown, or the failure of the read of the program runs: never an empty page. Built again only when
    /// a chip, an arrow or the picked week changes.
    public private(set) var page: Loaded<RunTrendsPage>

    private func build() -> Loaded<RunTrendsPage> {
        programRuns.map {
            RunTrendsPage(
                runs: runs,
                programRuns: $0,
                chip: chip,
                index: index,
                picked: picked,
                today: today,
                measures: measures)
        }
    }

    /// A chip tapped: its latest page.
    public func pick(_ chip: ProgressChip) {
        guard chip != self.chip else { return }
        self.chip = chip
        index = 0
        picked = nil
        page = build()
    }

    /// ‹: the page before this one.
    public func back() {
        guard case .loaded(let page) = page, page.canGoBack else { return }
        turns.turn(back: true)
        index = page.index + 1
        picked = nil
        self.page = build()
    }

    /// ›: the page after this one.
    public func forward() {
        guard case .loaded(let page) = page, page.canGoForward else { return }
        turns.turn(back: false)
        index = page.index - 1
        picked = nil
        self.page = build()
    }

    /// A finger on a graph, over week `week` of those shown: every graph shows that week (8a).
    public func pick(week: Int) {
        guard week != picked else { return }
        picked = week
        page = build()
    }

    /// The finger lifted: the averages again.
    public func release() {
        guard picked != nil else { return }
        picked = nil
        page = build()
    }
}

/// A page is the screen it was opened as: a path holds the model itself.
extension RunTrendsModel: nonisolated Hashable {
    public nonisolated static func == (lhs: RunTrendsModel, rhs: RunTrendsModel) -> Bool { lhs === rhs }
    public nonisolated func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}
