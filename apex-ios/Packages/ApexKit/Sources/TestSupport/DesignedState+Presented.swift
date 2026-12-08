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
            .exerciseEdit, .exerciseSetMax, .exerciseAddLink, .exerciseAddLinkFetched, .liveSetEditor,
            .liveSetEditorKilograms, .liveTimeEditor,
            .liveSkip,
            .liveAdd, .liveAddPicked, .liveAddFilter, .liveAddNoMatch, .liveAddNewExercise, .liveAddMade,
            .liveSwap, .liveSwapReason, .liveSwapSuggested, .liveWithoutProgramPicker,
            .runDetail, .runLog,
            .runLogPast, .runEdit:
            true
        default:
            false
        }
    }

    /// How far the picture scrolls the page from its top, in points, once it is drawn; past its end, to its end. 0, at
    /// its top, for every state but these: a scroll view cannot be told where to start, so the picture host scrolls
    /// it (`make run STATE=` opens at the top).
    public var scrolled: Double {
        switch self {
        // Ben's screenshot: Today's title half under the bar, where the bar's line is whole.
        case .homeScrolledLongName: 200
        // The mocks are of the tab's foot, where the section is.
        case .progressPastPrograms, .progressPastProgramsEmpty: .infinity
        // Resources, at Exercise detail's foot (the demo scrolled to its end).
        case .exerciseResources: .infinity
        // The open card (Suitcase Carry, Plank) is the page's last: the mocks are scrolled to it, above Continue.
        case .liveTimed, .liveFailure: .infinity
        default: 0
        }
    }
}
