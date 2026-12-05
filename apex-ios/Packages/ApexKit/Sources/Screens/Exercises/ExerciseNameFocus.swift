/// Whether the exercise form's name has the keyboard as the form opens (`ExerciseFormFields`).
enum ExerciseNameFocus {
    /// Edit exercise: the form opens on what it holds.
    case never
    /// All exercises' New exercise, which opens with no name.
    case whileEmpty
    /// New exercise from the live workout's picker, which opens with the name searched for, typing (n-a-form).
    case always
}
