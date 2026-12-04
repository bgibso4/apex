import Training

/// The lock-screen card's Log set (issue 153, 1b option D; docs/decisions/2026-12-01-lock-screen/, layout "5+"):
/// "Set 3 is logged as planned and set 4's rest starts. Anything other than the plan, you change in the app."
extension LiveWorkoutModel {
    // periphery:ignore - the card's Log set intent calls it, in the pull request after this one (plan 2026-12-04)
    /// Logs set `number` of `exerciseID` as the card's Log set names it: the tick's own `log`, at the set's numbers
    /// as the app shows them, so its rest starts from now and a rest still running ends. Only while the card still
    /// offers that set with the same words, `button`: a card drawn before the set was logged in the app, before the
    /// workout moved on, or before the set was removed or changed (Edit sets closes the numbers up) logs nothing,
    /// and never takes a set back. Nothing either while Edit sets is open, since the sets are changing.
    package func logFromCard(_ exerciseID: Exercise.ID, set number: Int, button: String) {
        guard
            !isEditingSets, let offered = glance.exercise, offered.logButton == button,
            offered.exerciseID == exerciseID, offered.set == number
        else {
            logger.info("The card's Log set is no longer the set to log: nothing logged")
            return
        }
        log(exerciseID, set: number)
    }
}
