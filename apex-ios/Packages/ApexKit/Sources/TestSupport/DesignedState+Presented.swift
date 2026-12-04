extension DesignedState {
    /// The states whose picture shows something the state itself presents over its screen: a sheet or a cover its
    /// model opens. The picture waits until it is presented: a state's sheet is presented a turn of the run loop after
    /// its screen is laid out, and on a busy Mac a picture once caught `overview.block` without its sheet. The
    /// picture host fails a state that presents something and is not here, so the list cannot fall behind. The
    /// system's dialog is asked for after the screen is shown instead (`openSystemDialog(in:)`).
    public var presentsOverScreen: Bool {
        switch self {
        case .homeCheckIn, .previewLift, .previewBlock, .previewStartAsks, .overviewLift, .overviewBlock,
            .overviewSchedule, .overviewAccessories, .historyFilter, .exercisesFilter, .exercisesNewMatches,
            .exerciseEdit, .exerciseSetMax, .exerciseAddLink, .liveSetEditor, .liveSetEditorKilograms, .liveTimeEditor,
            .liveSkip,
            .liveAdd, .liveAddPicked, .liveAddFilter,
            .runDetail, .runLog,
            .runLogPast, .runEdit:
            true
        default:
            false
        }
    }
}
