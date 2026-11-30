import Observation
import Training

/// Home's model, and the owner of the screens pushed over Home.
@Observable public final class HomeModel {
    /// The screens pushed over Home, the last one on top.
    public var path: [HomeDestination]
    /// Programs, pushed from Home. It makes the one read of the run the app is on, and Home shows its program from
    /// that read: the two screens can never disagree.
    public let programs: ProgramsModel

    public init(programs: ProgramsModel, path: [HomeDestination] = []) {
        self.programs = programs
        self.path = path
    }

    /// The program the app is on, or that none is active, or the failure of the read that would say which. Never
    /// "no program" without a read that found none.
    public var program: Loaded<HomeProgram> {
        programs.activeCard.map { card in card.map(HomeProgram.active) ?? .none(eyebrow: noProgramEyebrow) }
    }

    /// Which card is at the top of Home: the screen fades it in when this changes.
    public var topCard: HomeTopCard {
        switch program {
        case .loaded(.active(let card)): .program(card.id)
        case .loaded(.none): .noProgram
        case .failed: .failed
        }
    }

    /// Reads again, and shows an open overview the run as the read found it, on the day it is now. The screen
    /// calls it each time it appears, the app when it comes back from the background (the day changes under an
    /// app left open), and an overview once it has paused, resumed or ended its run.
    public func refresh() {
        programs.refresh()
        for case .overview(let overview) in path {
            guard let run = programs.activeRun, run.isSameRun(as: overview.run) else {
                // An overview is of the run the app is on. When the read no longer finds that run (it failed, or
                // the app is on another) the overview goes, and Home says what the read found: left on top it
                // would go on showing what could no longer be read.
                path = []
                return
            }
            overview.show(run)
        }
    }

    /// "Choose a program": opens Programs.
    public func openPrograms() {
        path = [.programs]
    }

    /// The active program's card on Home: opens its overview. With one already on the path it goes back to that
    /// one, so the active program's card in Programs, reached through the overview's menu, never stacks a second.
    /// With no program active it opens nothing.
    public func openOverview() {
        if let open = path.firstIndex(where: \.isOverview) {
            path = Array(path[...open])
            return
        }
        // A write to the run is followed by a read. Paused or resumed, the overview is shown what was read. Ended,
        // the run is no longer the app's: the read takes its overview off the path, and Home says what it found.
        // The Program summary End should land on is a later segment (roadmap, 15).
        let overview = programs.overview(
            browse: { [weak self] in self?.path.append(.programs) }, changed: { [weak self] in self?.refresh() })
        guard let overview else { return }
        path.append(.overview(overview))
    }

    /// A program's card in Programs: the active program's opens its overview, another's its preview. An id that is
    /// no program's opens nothing.
    public func open(program id: Program.ID) {
        if let preview = programs.preview(of: id, started: { [weak self] in self?.programStarted() }) {
            path.append(.preview(preview))
        } else if case .loaded(let active?) = programs.activeCard, active.id == id {
            openOverview()
        }
    }

    /// Start went through: back to Home, which now shows the program.
    private func programStarted() {
        path = []
        refresh()
    }

    /// The line above the "No Active Program" card: the program whose run ended last, and that run's last day
    /// (home-decisions 13d: "Pillars ended Aug 20"). Nil when no program has ever ended.
    private var noProgramEyebrow: String? {
        programs.lastEnded.map { "\($0.name) ended \($0.endedOn.monthAndDay)" }
    }
}
