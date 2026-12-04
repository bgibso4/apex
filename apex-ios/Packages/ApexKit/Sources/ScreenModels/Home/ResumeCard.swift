import Foundation
import Training

/// Home's Today card while a workout is open: when it started, what it is, where he is in it and for how long, a
/// segment per exercise, and Resume Workout. Design: Home Explorations 10a (Locked), its bar 11a ii (Locked), its
/// button 20c (a primary alone). Not a designed state: the Home demo has no switch for it.
public nonisolated struct ResumeCard: Equatable, Sendable {
    /// An exercise's segment of the bar (11a ii): done grey, the current one blue, the rest the track.
    public enum Segment: Equatable, Sendable {
        case done, current, ahead
    }

    /// "In progress · started 8:12", in the zone he started in, as 10a writes it.
    public let eyebrow: String
    /// The session's name.
    public let title: String
    /// "Exercise 3 of 6 · Trap Bar Deadlift", "All 6 exercises logged", or "No exercises yet" for a workout
    /// without a program with none in it yet. The elapsed time follows it (`line(at:)`).
    public let progress: String
    public let segments: [Segment]
    public let primary = "Resume Workout"
    /// When the workout started: the elapsed time counts from it.
    public let startedAt: Date

    /// The open `record` of `session` in `program` (nil: without one, `Program.Session.withoutProgram`). Every member of a superset is an exercise, as the live workout
    /// counts them; done is every set logged (`LiveWorkout.Entry.isFinished`), and the current one is the one the
    /// live workout opens (`LiveWorkout.firstUnfinished`: in a superset, its open member), so Home names what
    /// Resume opens.
    init(_ record: WorkoutRecord, of session: Program.Session, in program: Program?) {
        let workout = LiveWorkout(program: program, session: session, record: record, maxes: [:])
        let exercises = workout.exercises
        let current = workout.firstUnfinished
        eyebrow = "In progress · started \(Self.startTime(of: record))"
        title = session.name
        progress =
            exercises.firstIndex { $0.exercise.id == current }
            .map { "Exercise \($0 + 1) of \(exercises.count) · \(exercises[$0].exercise.name)" }
            ?? (exercises.isEmpty ? ActionCard.emptyWorkout.title : "All \(exercises.count) exercises logged")
        segments = exercises.map { entry in
            entry.isFinished ? .done : entry.exercise.id == current ? .current : .ahead
        }
        startedAt = record.startedAt
    }

    /// The open `record` of a workout without a program: "Workout".
    static func withoutProgram(_ record: WorkoutRecord) -> Self {
        Self(record, of: .withoutProgram, in: nil)
    }

    /// "Exercise 3 of 6 · Trap Bar Deadlift · 19:24": the progress and the time since the start at `moment`, on the
    /// live workout's clock.
    public func line(at moment: Date) -> String {
        "\(progress) · \(LiveWorkoutModel.clock(moment.timeIntervalSince(startedAt)))"
    }

    /// "8:12": the hour and minute 10a writes, with no AM or PM.
    private static func startTime(of record: WorkoutRecord) -> String {
        var style = Date.FormatStyle(locale: .english).hour(.defaultDigits(amPM: .omitted)).minute(.twoDigits)
        style.timeZone = record.zone
        return record.startedAt.formatted(style)
    }
}
