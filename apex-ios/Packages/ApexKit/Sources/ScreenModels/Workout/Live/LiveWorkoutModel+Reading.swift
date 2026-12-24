import Core
import Foundation
import Training

/// Reading the workout again, and the four-hour question each read may ask.
extension LiveWorkoutModel {
    /// Reads the workout again after another screen changed the data (the bell), with its program and the
    /// catalogue as that read found them (Edit exercise may have renamed or retyped an exercise); nil keeps each.
    func show(_ record: WorkoutRecord, of program: Program? = nil, catalog: ExerciseCatalog? = nil) {
        if let program, let session = program.sessions.first(where: { $0.id == session.id }) {
            (self.program, self.session) = (program, session)
        }
        if let catalog { self.catalog = catalog }
        self.record = record
        readMeasures()
        readHistories(of: record.changes.map(\.exerciseID).filter { !historiesRead.contains($0) })
        rebuild()
        askIfOld()
    }

    /// The workout from what has been read: a main lift's weight planned to the Weight setting's step
    /// (`Measures.plannedWeight`: 5 lb, 2.5 kg), so a kg weight filled in is the one the plan shows.
    func rebuild() { workout = built(record) }

    /// `record` as a workout, from what has been read: the one way the model builds one, so the edit view's draw
    /// (`shownWorkout`) plans weights as the workout does.
    func built(_ record: WorkoutRecord) -> LiveWorkout {
        LiveWorkout(
            program: program,
            session: session,
            record: record,
            maxes: maxes,
            last: last,
            histories: histories,
            plannedWeight: measures.plannedWeight,
            catalog: catalog)
    }

    /// Reads the Weight setting into `measures`. A failed read keeps the unit the weights were shown in (a workout
    /// in progress is never closed over it) and is said once, when it starts failing: every write reads again, so
    /// saying it on each read would bring the alert back on every set. An alert already up is not replaced.
    func readMeasures() {
        do {
            measures = Measures(try storage.units())
            unitsUnread = false
        } catch {
            logger.error("Could not read the units: \(String(describing: error), privacy: .public)")
            // Not while another alert is up: it is said on the first read after that one is dismissed.
            guard !unitsUnread, failure == nil else { return }
            unitsUnread = true
            failureTitle = "Could not read your Weight setting"
            failure = StorageFailure(reason: String(describing: error))
        }
    }

    /// Asks the four-hour question when the workout is that old and nothing else is being asked: on opening, and
    /// on every read after, so an app left open overnight asks when it comes back (it reads again then).
    func askIfOld() {
        guard !resumedOld, question == nil, now().timeIntervalSince(record.startedAt) > Self.staleAfter else { return }
        question = .stale
    }
}
