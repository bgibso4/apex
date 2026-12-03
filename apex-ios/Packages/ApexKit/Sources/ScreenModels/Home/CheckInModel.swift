import Core
import Foundation
import OSLog
import Observation
import Training

/// Home's next-day pain check-in: the card while one is due, the sheet it opens, the value picked there, Save and
/// Not now. Due from 18 h to 48 h after the latest finished workout of any run, while it has no answer
/// (`PainCheckIn.isDue(at:)`; home-decisions turns 21 and 22), whatever the program. Read with each read of Home, on
/// the moment of the read: a window that opens while the app sits open shows at the next read (the bell, or the app
/// coming back to the foreground).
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

    private let storage: any CheckInStorage
    /// The app's programs as `ProgramsModel` has them at each read, so an exercise edited since this model was
    /// made is named as edited (`ExerciseCatalog`).
    private let programs: () -> [Program]
    private let today: () -> Day
    private let now: () -> Date
    private let zone: () -> TimeZone
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    init(
        storage: any CheckInStorage,
        programs: @autoclosure @escaping () -> [Program],
        today: @escaping () -> Day,
        now: @escaping () -> Date,
        zone: @escaping () -> TimeZone
    ) {
        self.storage = storage
        self.programs = programs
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

    /// Save: keeps the value picked as the workout's answer, now, where the phone is; the sheet closes and the card
    /// goes with the read after it (no toast: the collapse is the confirmation, the owner on 2026-11-10). With
    /// nothing picked it does nothing. A write that fails is said, and the sheet and the card stay.
    public func save() {
        guard let pain, let asking else { return }
        let failed = StorageFailure.writing(failureTitle, logger: logger) {
            try storage.ratePain(pain, ofWorkout: asking.workoutID, at: now(), in: zone())
        }
        guard let failed else {
            saves += 1
            self.asking = nil
            refresh()
            return
        }
        failure = failed
    }

    /// Reads the latest finished workout again, on the moment it is now. A workout of a program or session this
    /// build lacks costs only the card and is logged, as the evening card's does: Home is not taken away for it.
    func refresh() {
        let moment = now()
        card = Loaded.reading("The check-in", logger: logger) { try storage.latestFinishedWorkout() }
            .map { check in
                guard let check, check.isDue(at: moment) else { return nil }
                guard
                    let session = programs().first(where: { $0.id == check.programID })?.sessions
                        .first(where: { $0.id == check.workout.sessionID })
                else {
                    logger.error(
                        "The check-in's workout is of a session this build lacks: \(check.programID, privacy: .public) \(check.workout.sessionID, privacy: .public)"
                    )
                    return nil
                }
                return CheckInCard(check.workout, session: session.name, today: today())
            }
        // With nothing to ask, or a read that failed, no sheet stays open on it.
        guard case .loaded(.some) = card else {
            asking = nil
            return
        }
    }
}
