import Foundation
import Observation
import Training

/// Home's model, and the owner of the screens pushed over Home.
@Observable public final class HomeModel {
    /// The screens pushed over Home, the last one on top.
    public var path: [HomeDestination]
    /// Programs, pushed from Home. It makes the one read of the run the app is on, and Home shows its program from
    /// that read: the two screens can never disagree.
    public let programs: ProgramsModel

    private let lastEnded: EndedProgram?
    private let calendar: Calendar

    public init(
        programs: ProgramsModel, lastEnded: EndedProgram?, calendar: Calendar, path: [HomeDestination] = []
    ) {
        self.programs = programs
        self.lastEnded = lastEnded
        self.calendar = calendar
        self.path = path
    }

    /// The program the app is on, or that none is active, or the failure of the read that would say which. Never
    /// "no program" without a read that found none.
    public var program: Loaded<HomeProgram> {
        programs.activeCard.map { card in card.map(HomeProgram.active) ?? .none(eyebrow: noProgramEyebrow) }
    }

    /// Reads again. The screen calls it each time it appears, and the app when it comes back from the background:
    /// the day changes under an app left open.
    public func refresh() {
        programs.refresh()
    }

    /// "Choose a program", and the active program's card: both open Programs.
    public func openPrograms() {
        path = [.programs]
    }

    /// A program's card in Programs: opens its preview. The active program has none, so its card opens nothing.
    public func openPreview(of id: Program.ID) {
        let preview = programs.preview(of: id) { [weak self] in self?.programStarted() }
        guard let preview else { return }
        path.append(.preview(preview))
    }

    /// Start went through: back to Home, which now shows the program.
    private func programStarted() {
        path = []
        refresh()
    }

    /// The line above the "No Active Program" card: the program that last ended and its day, in the calendar's time
    /// zone. Nil when no program has ever ended.
    private var noProgramEyebrow: String? {
        guard let lastEnded else { return nil }
        let day = Date.FormatStyle(locale: Locale(identifier: "en_US"), calendar: calendar, timeZone: calendar.timeZone)
            .month(.abbreviated).day()
        return "\(lastEnded.name) ended \(lastEnded.endedOn.formatted(day))"
    }
}
