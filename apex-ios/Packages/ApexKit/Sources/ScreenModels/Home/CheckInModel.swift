import Core
import Foundation
import OSLog
import Observation
import Training

/// Home's next-day pain check-in: the card while one is due, the sheet it opens, the value picked there, Save and
/// Not now. It asks about the newest run logged on the Run tab, on the day after its day and the day after that,
/// while its Pain after is not given (`PainCheckIn.isDue`; home-decisions turns 21 and 22; Ben, 2026-12-03: "runs
/// only"), whatever the program. Save writes that run's Pain after. Read with each read of Home, on the day of the
/// read: a run logged or edited since shows at the next read (the bell, or the app coming back to the foreground).
@Observable public final class CheckInModel {
    /// The card, nil when nothing is due, or the failure of the read that would say which.
    public private(set) var card: Loaded<CheckInCard?> = .loaded(nil)
    /// The card the sheet is open on, nil while it is closed. The sheet draws this copy, so it keeps its words while
    /// it closes after a Save, whatever the read after it found. The sheet's handle, the scrim and a swipe set it
    /// nil, as Not now does.
    public var asking: CheckInCard?
    /// The value picked on the sheet: none until the scale is touched (turn 21b: no default).
    public private(set) var pain: Int?
    /// A Save that could not be written. It is said on the sheet: a write that fails never looks done.
    public var failure: StorageFailure?
    public let failureTitle = "Could not save the check-in"
    /// How many Saves have been written: the success haptic's trigger (APEX README, Haptics: "saving the
    /// check-in"), on Home, since the sheet goes as it plays.
    public private(set) var saves = 0
    /// The check-in's reminder at 8:00 the morning after the newest run (plan 2026-12-03-run-check-in, part 2):
    /// while its Pain after is not given, Pain check-in is on, and that morning is still ahead. Home schedules it.
    public private(set) var reminder: Notice?

    private let storage: any RunLogStorage & UnitsStorage & NotificationSettingsStorage
    private let today: () -> Day
    private let now: () -> Date
    private let zone: () -> TimeZone
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    init(
        storage: any RunLogStorage & UnitsStorage & NotificationSettingsStorage,
        today: @escaping () -> Day,
        now: @escaping () -> Date,
        zone: @escaping () -> TimeZone
    ) {
        self.storage = storage
        self.today = today
        self.now = now
        self.zone = zone
        refresh()
    }

    /// Whether Save does anything: once a value is picked.
    public var canSave: Bool { pain != nil }

    /// The card: opens the sheet with nothing picked.
    public func ask() {
        guard case .loaded(let card?) = card else { return }
        pain = nil
        asking = card
    }

    /// A tap or a drag on the scale, held to its ends (`PainCheckIn.scale`).
    public func pick(_ value: Int) {
        pain = min(PainCheckIn.scale.upperBound, max(PainCheckIn.scale.lowerBound, value))
    }

    /// Not now: the sheet closes, nothing is kept, and the card stays until its window ends.
    public func notNow() {
        asking = nil
    }

    /// Save: keeps the value picked as the run's Pain after, read again so an edit made meanwhile is kept; the sheet
    /// closes and the card goes with the read after it (no toast: the collapse is the confirmation, the owner on
    /// 2026-11-10). With nothing picked it does nothing. A run deleted meanwhile is not brought back and the Save is
    /// not counted. A write that fails is said, and the sheet and the card stay.
    public func save() {
        guard let pain, let asking else { return }
        var wrote = false
        let failed = StorageFailure.writing(failureTitle, logger: logger) {
            guard var run = try storage.loggedRuns().first(where: { $0.id == asking.runID }) else { return }
            run.painAfter = pain
            try storage.saveRun(run)
            wrote = true
        }
        guard let failed else {
            if wrote { saves += 1 }
            self.asking = nil
            refresh()
            return
        }
        failure = failed
    }

    /// Reads the newest run and the units again, on the day it is now: the card, and the reminder from the same read.
    func refresh() {
        let today = today()
        var reminder: Notice?
        card = Loaded.reading("The check-in", logger: logger) {
            // Settings' Pain check-in off: never shown, never reminded (the notifications brief, 2026-12-03).
            guard try storage.notificationSettings().painCheckIn else { return nil }
            guard let run = try storage.loggedRuns().first, run.painAfter == nil else { return nil }
            let measures = Measures(try storage.units())
            let morning = Notice(painCheckIn: run, measures: measures, zone: zone())
            if morning.firesAt > now() { reminder = morning }
            guard PainCheckIn.isDue(run, on: today) else { return nil }
            return CheckInCard(run, measures: measures, today: today)
        }
        self.reminder = reminder
        // With nothing to ask, or a read that failed, no sheet stays open on it.
        guard case .loaded(.some) = card else {
            asking = nil
            return
        }
    }
}
