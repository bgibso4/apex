#if DEBUG
    import ScreenModels

    /// The device lab's Sheets exhibit (Ben, 2026-12-07: "You could just show with the sheets on there"): one row per
    /// sheet the app presents, each opened as the app opens it, over its own screen, on a designed state's sample data
    /// in memory, so nothing is written to APEX Dev's database. A sheet opened from two screens is one row, on the
    /// screen whose state opens it.
    ///
    /// The cases are in the order the sheets open, shortest first: a sheet as tall as its content first, by the
    /// height its state's picture shows it opening at on the simulator (2026-12-07: Set editor 354 pt
    /// to Edit exercise 783 pt, the keyboard up where the sheet types), then the large sheets (811 pt). Note has no
    /// picture: it is placed by its content, a field on the keyboard as Add link is, with one row of chips less. Edit
    /// link has none either: it is Add link's sheet with the link's preview row, so just after it.
    public enum LabSheet: CaseIterable, Identifiable, Sendable {
        case setEditor
        case exerciseFilter
        case checkIn
        case block
        case setMax
        case skip
        case changeSchedule
        case note
        case addLink
        case editLink
        case editExercise
        case lift
        case accessories
        case historyFilter
        case newExercise
        case reorder
        case addExercise
        case swap
        case logRun
        case runDetail

        public var id: Self { self }

        /// The sheet's name, in plain words.
        public var title: String {
            switch self {
            case .setEditor: "Set editor"
            case .exerciseFilter: "Filter exercises"
            case .checkIn: "Check-in"
            case .block: "Block"
            case .setMax: "Set est. 1RM"
            case .skip: "Finish with exercises not logged"
            case .changeSchedule: "Change schedule"
            case .note: "Note"
            case .addLink: "Add link"
            case .editLink: "Edit link"
            case .editExercise: "Edit exercise"
            case .lift: "A lift's progression"
            case .accessories: "Accessories"
            case .historyFilter: "Filter history"
            case .newExercise: "New exercise"
            case .reorder: "Reorder"
            case .addExercise: "Add exercise"
            case .swap: "Swap"
            case .logRun: "Log a run · Edit run"
            case .runDetail: "A run's detail"
            }
        }

        /// The screen it opens over, and any other that opens the same sheet.
        public var screen: String {
            switch self {
            case .setEditor, .skip, .note, .reorder, .addExercise, .swap: "Live workout"
            case .exerciseFilter, .newExercise: "All exercises"
            case .checkIn: "Home"
            case .block, .lift: "Program preview · Program overview"
            case .setMax: "Program preview's Start · Exercise detail"
            case .changeSchedule, .accessories: "Program overview"
            case .addLink, .editLink, .editExercise: "Exercise detail"
            case .historyFilter: "History"
            case .logRun, .runDetail: "Run · History"
            }
        }

        /// The app with this sheet open over its screen, on the state's sample data in a database in memory.
        @MainActor public func appModel() -> AppModel {
            let app = state.appModel()
            switch self {
            case .note: app.workout.live?.openNote("barbell-row")
            case .reorder: app.workout.live?.openReorder()
            case .editLink:
                if case .exercise(let detail, nil) = app.progress.path.last, let link = detail.links.first {
                    detail.openEdit(link)
                }
            default: break
            }
            return app
        }

        /// The designed state that opens the sheet; Note and Reorder have none, so they open over the live workout's
        /// Exercises, and Edit link over Exercise detail's Resources, on its first link.
        var state: DesignedState {
            switch self {
            case .setEditor: .liveSetEditor
            case .exerciseFilter: .exercisesFilter
            case .checkIn: .homeCheckIn
            case .block: .previewBlock
            case .setMax: .previewStartAsks
            case .skip: .liveSkip
            case .changeSchedule: .overviewSchedule
            case .note, .reorder: .liveExercises
            case .addLink: .exerciseAddLink
            case .editLink: .exerciseResources
            case .editExercise: .exerciseEdit
            case .lift: .previewLift
            case .accessories: .overviewAccessories
            case .historyFilter: .historyFilter
            case .newExercise: .exercisesNewMatches
            case .addExercise: .liveAdd
            case .swap: .liveSwap
            case .logRun: .runLog
            case .runDetail: .runDetail
            }
        }
    }
#endif
