extension Program.Session {
    /// What a workout without a program is said and planned as (plan 2026-12-04-workout-without-a-program): titled
    /// "Workout", nothing planned, no protocols, and no kind, since Upper, Lower and Run are a program's words. It
    /// is in no program and never stored (the workout's session is NULL), so its id and weekday are never read:
    /// a session's weekday is only read through its program's `sessions(on:)` and `trainingDays`.
    public static let withoutProgram = Program.Session("Workout", id: "without-a-program", on: .sunday)
}
