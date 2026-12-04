/// Everything the app's screens read and write, as one storage: Programs' one read takes the run, what ended,
/// and the workouts of the run together, so every tab is of one read. The app's database implements it all.
public typealias AppStorage = ProgramsStorage & WorkoutStorage & HistoryStorage & SessionDetailStorage
    & ExercisesStorage & UnitsStorage & RunLogStorage & NotificationSettingsStorage & OldRecordsImport
