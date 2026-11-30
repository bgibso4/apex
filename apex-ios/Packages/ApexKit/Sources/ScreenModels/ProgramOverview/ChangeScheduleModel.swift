import Core
import OSLog
import Observation
import Training

/// Change schedule, the sheet from the overview's menu: the day the week opens on is picked, Your week shows what
/// that makes of the week, and Save records it. Only the day the week starts changes: the training days belong to
/// the program, and every session keeps its place in the week. Design: APEX README, Program actions; overview-
/// decisions, turns 20 to 22 (24a, 24c); the wording is the overview demo's (design/export/app/program.dc.html).
@Observable public final class ChangeScheduleModel: Identifiable {
    public let title = "Change schedule"
    /// Under the title.
    public let line = "Pick the day your week starts"
    public let pillsLabel = "Week starts on"
    public let weekLabel = "Your week"
    public let saveLabel = "Save"

    /// The day picked. The sheet opens on the day the run's weeks open on.
    public private(set) var chosen: Weekday
    /// A choice that could not be written. It is said over the sheet, which stays: a write that fails never looks
    /// done.
    public var failure: StorageFailure?
    public let failureTitle: String

    /// The run on the day the sheet was last shown for.
    private var progress: RunProgress
    private let storage: any ProgramsStorage
    private let today: () -> Day
    private let saved: () -> Void
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    /// `today` is the day it is now; `saved` is called once Save has gone through.
    init(
        progress: RunProgress, storage: any ProgramsStorage, today: @escaping () -> Day, saved: @escaping () -> Void
    ) {
        self.progress = progress
        self.storage = storage
        self.today = today
        self.saved = saved
        chosen = progress.run.weekOpens
        failureTitle = "Could not reschedule \(progress.program.name)"
    }

    /// The seven days, in the order of the program's week, the picked one marked.
    public var pills: [DayPill] {
        progress.program.weekStart.week.map { DayPill($0, isChosen: $0 == chosen) }
    }

    /// Your week: the seven days from the one picked, each with its session or Rest. It changes at once when
    /// another day is picked (motion-decisions turn 5, p6).
    public var rows: [ScheduleRow] {
        asChosen.week(of: progress.program).map(ScheduleRow.init)
    }

    /// Under Your week: when the day picked starts, "Starts next week, Wed Aug 26. This week stays as it is.", or,
    /// with nothing for Save to change and the week the run is in open on that day, "Your week starts on Monday
    /// now." While the run is paused the next week has no day until it is resumed, and the line gives none.
    public var note: String {
        guard let week = progress.week else { return "" }
        let opened = progress.run.firstDay(ofWeek: week, of: progress.program)?.weekday
        if chosen == progress.run.weekOpens, chosen == opened {
            return "Your week starts on \(chosen.name) now."
        }
        let opens = asChosen.firstDay(ofWeek: week + 1, of: progress.program)
        let when = opens.map { ", \($0.weekday.short) \($0.monthAndDay)" } ?? ""
        return "Starts next week\(when). This week stays as it is."
    }

    /// A pill: picks its day.
    public func choose(_ weekday: Weekday) {
        chosen = weekday
    }

    /// Save: the day picked is recorded as chosen on the day it is now, which may not be the day the sheet was
    /// opened. With the day the run's weeks already open on picked there is nothing to record.
    public func save() {
        if chosen != progress.run.weekOpens {
            failure = StorageFailure.writing(failureTitle, logger: logger) {
                try storage.chooseWeekStart(chosen, on: today())
            }
        }
        if failure == nil { saved() }
    }

    /// Shows the run on another day: the day changes under a sheet left open.
    func show(_ progress: RunProgress) {
        self.progress = progress
    }

    /// The run as Save would leave it: what the sheet shows is worked out as the overview's dates are afterwards.
    private var asChosen: ProgramRun { progress.run.choosing(chosen, on: progress.today) }
}
