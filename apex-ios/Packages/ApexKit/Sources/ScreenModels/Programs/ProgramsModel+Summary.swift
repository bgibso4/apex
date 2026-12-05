import Core
import Foundation
import Training

// A run's Program summary and its story: Home's, End program's, Workout complete's and Replay the story's.
extension ProgramsModel {
    /// The Program summary of the run the app is on once it is past its last week (Home's program-complete card),
    /// else of the run that ended last (Home's ended card, and End program). Nil mid-program (NEEDS BEN 1), and with
    /// no run to report. Its Recovery card is read from `recovery`.
    func summary(recovery: (any RecoverySource)?) -> ProgramSummaryModel? {
        if let active = activeProgress {
            guard active.isFinished else { return nil }
            return summary(of: active, endedOn: nil, recovery: recovery)
        }
        return lastEnded.map { summary(of: $0.progress, endedOn: $0.endedOn, recovery: recovery) }
    }

    /// The summary of the run `progress`, ended on `endedOn`, its "Replay the story" answered by `replay`.
    private func summary(
        of progress: RunProgress, endedOn: Day?, recovery: (any RecoverySource)?
    ) -> ProgramSummaryModel {
        let summary = ProgramSummaryModel(
            progress: progress, endedOn: endedOn, storage: storage, programs: programs, recovery: recovery)
        summary.replays = { [weak self] in self?.replay($0) }
        return summary
    }

    /// The story of `summary`'s run told again from its summary (its "Replay the story"): no View program summary,
    /// and ✕ goes back to the summary.
    package func review(replaying summary: ProgramSummaryModel) -> ProgramReviewModel {
        ProgramReviewModel(summary: summary, of: summary.program, units: units(), opened: .replay)
    }

    /// The Program review of the run the app is on, when finished workout `id` did its last session
    /// (`RunProgress.didLastSession`): Workout complete's Done opens it (3c). Its Program summary, which View
    /// program summary opens, is the same run's, read mid-run (the summary's own way in waits for the run's last
    /// week to end), its Recovery card read from `recovery`. Nil for any other workout, and with no run.
    package func review(after id: UUID, recovery: (any RecoverySource)?) -> ProgramReviewModel? {
        guard let active = activeProgress, active.didLastSession(id) else { return nil }
        return ProgramReviewModel(
            summary: summary(of: active, endedOn: nil, recovery: recovery),
            of: active.program,
            units: units(),
            opened: .finished
        )
    }

    /// The Weight setting, for a review's weights.
    private func units() -> Loaded<Units> { .reading("The units", logger: logger) { try storage.units() } }
}
