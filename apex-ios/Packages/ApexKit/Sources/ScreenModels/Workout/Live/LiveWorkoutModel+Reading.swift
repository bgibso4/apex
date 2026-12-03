import Foundation
import Training

/// Reading the workout again, and the four-hour question each read may ask.
extension LiveWorkoutModel {
    /// Reads the workout again after another screen changed the data (the bell), with its program as that read
    /// found it (Edit exercise may have renamed or retyped an exercise of it).
    func show(_ record: WorkoutRecord, of program: Program? = nil) {
        if let program, let session = program.sessions.first(where: { $0.id == session.id }) {
            (self.program, self.session) = (program, session)
        }
        self.record = record
        readHistories(of: record.changes.map(\.exerciseID).filter { !historiesRead.contains($0) })
        workout = LiveWorkout(
            program: self.program, session: session, record: record, maxes: maxes, last: last, histories: histories)
        askIfOld()
    }

    /// Asks the four-hour question when the workout is that old and nothing else is being asked: on opening, and
    /// on every read after, so an app left open overnight asks when it comes back (it reads again then).
    func askIfOld() {
        guard !resumedOld, question == nil, now().timeIntervalSince(record.startedAt) > Self.staleAfter else { return }
        question = .stale
    }
}
