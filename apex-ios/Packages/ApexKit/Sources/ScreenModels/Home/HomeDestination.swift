/// A screen pushed over Home, inside the Home tab.
public nonisolated enum HomeDestination: Hashable, Sendable {
    case programs
    /// A program's preview, with the model of that screen: it lives as long as the screen is on the path.
    case preview(ProgramPreviewModel)
    /// The active program's overview, with the model of that screen.
    case overview(ProgramOverviewModel)
    /// A session's preview, opened from a session's row in either of those.
    case session(SessionPreview)
    /// Calendar, from This week.
    case calendar(CalendarModel)
    /// History, from Calendar's History button.
    case history(HistoryModel)
    /// Every run that has ended, from Programs' history button.
    case pastPrograms(PastProgramsModel)
    /// A finished workout, from a History row.
    case sessionDetail(SessionDetailModel)
    /// A run's report: from Home's program-complete card and ended card, and in the overview's place once End
    /// program has ended its run.
    case summary(ProgramSummaryModel)
    /// A lift's Exercise detail, from Session detail's exercise card or a Program summary row, with the page of it
    /// shown (nil for its own).
    case exercise(ExerciseDetailModel, ExerciseDetailModel.Subpage?)
    /// Settings, from Home's gear.
    case settings(SettingsModel)
    /// What Settings' Bring over old records brought over, pushed over Settings once it went through. On the path,
    /// not under the row, which the import's own write takes away.
    case bringOverReport(BringOverReport)
    /// The Backup page, from Settings' Backup row (Ben's pick B, 2026-12-08).
    case backup(BackupModel)
    /// One copy's page, from a row of the Backup page.
    case backupCopy(BackupCopyModel)

    var isOverview: Bool {
        if case .overview = self { true } else { false }
    }
}
