import Core
import OSLog
import Observation
import Training

/// Programs' model (the Library): every built-in program as a card, the active one alone under "Active".
/// Design: APEX README, "Lists, search, filters" › Programs; overview-decisions, Library turns 1 to 4.
@Observable public final class ProgramsModel {
    /// The cards in their sections, or the failure of the read they come from.
    public private(set) var content: Loaded<[ProgramsSection]> = .loaded([])

    private let programs: [Program]
    private let storage: any ProgramsStorage
    private let today: () -> Day
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    /// `today` is the day it is now.
    public init(programs: [Program], storage: any ProgramsStorage, today: @escaping () -> Day) {
        self.programs = programs
        self.storage = storage
        self.today = today
        refresh()
    }

    /// Reads the run and the day again. The screen calls it each time it appears: the day changes under an app
    /// left open, and the run changes when a program is started. A read that fails takes the programs off the
    /// screen and puts the failure there: it must never look like no program.
    public func refresh() {
        do {
            content = .loaded(makeSections(run: try storage.currentRun()))
        } catch {
            let failure = StorageFailure(reason: String(describing: error))
            logger.error("The current run could not be read: \(failure.reason, privacy: .public)")
            content = .failed(failure)
        }
    }

    private func makeSections(run: ProgramRun?) -> [ProgramsSection] {
        let today = today()
        guard let run, let active = programs.first(where: { $0.id == run.programID }) else {
            if let run {
                logger.error("The current run's program is not built in: \(run.programID, privacy: .public)")
            }
            return [ProgramsSection(label: nil, cards: programs.map { ProgramCard($0, today: today) })]
        }
        let others = programs.filter { $0.id != active.id }.map { ProgramCard($0, today: today) }
        let activeSection = ProgramsSection(label: "Active", cards: [ProgramCard(active, run: run, today: today)])
        return others.isEmpty
            ? [activeSection] : [activeSection, ProgramsSection(label: "All programs", cards: others)]
    }
}
