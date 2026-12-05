import Core
import Foundation
import ScreenModels
import Store
import Training

/// The Exercise detail states over the Progress demo's sample (`progress()`): which screen opens, the sheet over it,
/// and what each adds to the store. Moved from `HistoryFixture.swift` on 2026-12-04 (link previews), as that file
/// met its length.
extension DesignedState {
    /// Exercise detail: Back Squat's tile (`openSquat`), or opened from All exercises' row: Hammer Curl (the Accessory demo), the Long Name demo's
    /// exercise, Back Squat (whose ••• Archive is tapped once it is shown: `openSystemDialog`); or the Archived screen.
    @MainActor func openExercise(on progress: ProgressModel) {
        // Every exercise state but these four opens on Back Squat's tile.
        if ![.exerciseAccessory, .exerciseArchiveAsk, .exerciseLongName, .exercisesArchived].contains(self) {
            openSquat(on: progress)
            if case .exercise(let detail, nil) = progress.path.last { openSheet(over: detail) }
            return
        }
        progress.openAllExercises()
        guard case .allExercises(let exercises)? = progress.path.first else { return }
        switch self {
        case .exerciseAccessory: exercises.open("hammer-curl")
        case .exerciseArchiveAsk: exercises.open("back-squat")
        case .exerciseLongName:
            guard let id = exercises.sections.flatMap(\.rows).first(where: { $0.name == Self.longName })?.id
            else { return }
            exercises.open(id)
        default: exercises.openArchived()
        }
    }

    /// Edit exercise's sheet, Set est. 1RM's with the mock's 320 typed (e2a), or Add link's, empty or with the demo's
    /// first sample pasted, over Back Squat.
    @MainActor private func openSheet(over detail: ExerciseDetailModel) {
        switch self {
        case .exerciseEdit: detail.openEdit()
        case .exerciseSetMax:
            detail.openSetMax()
            detail.settingMax?.draft = "320"
        case .exerciseAddLink: detail.openAddLink()
        case .exerciseAddLinkFetched:
            detail.openAddLink()
            detail.pasteLink(Self.pastedLink)
        default: break
        }
    }

    /// Add link with the demo's first sample pasted (`exercise.addLinkFetched`): its preview lands at once, from the
    /// stand-in with no wait. Every other state keeps none. The title is the first words of the demo's ("Pause
    /// squats: owning the bottom position"), on one line: where the Title field broke the demo's two lines varied
    /// between pictures on a busy Mac (1 in 7), so a picture of them would be flaky.
    @MainActor func setLinkPreviews(on programs: ProgramsModel) {
        guard self == .exerciseAddLinkFetched else { return }
        programs.linkPreviews = FixedLinkPreviews([
            "https://" + Self.pastedLink: LinkPreview(
                title: "Pause squats", image: LinkPictures.youTube)
        ])
        programs.previewWait = { _ in }
    }

    /// The Exercise demo's first Paste sample, as its field shows it.
    private static let pastedLink = "youtube.com/watch?v=bEv6CCg2BC8"

    /// The Long Name demo's exercise (46a): an added one, so it has no history.
    private static let longName = "Single-Arm Dumbbell Romanian Deadlift"

    /// What the exercise states add to the sample: the Long Name demo's exercise; Back Squat's note (Exercise detail
    /// and Edit exercise) and Resources' links (Exercise detail, under the fold); and for the Archived screen Back
    /// Squat archived the day before and Hammer Curl in July; for a kilograms state, the Weight setting at kg.
    func exercisesAddedAndArchived(in store: Store) throws {
        if [.progressKilograms, .exerciseKilograms].contains(self) { try store.setWeightUnit(.kilograms) }
        if self == .exerciseLongName { try store.add(ExerciseFields(name: Self.longName)) }
        // e3c: 320 set by hand after the sample's last squat, so Now is his.
        if self == .exerciseSetByHand { try store.setEstimatedMax(320, for: "back-squat") }
        // The demo's Back Squat has its note, which Edit exercise shows, and Resources' links under the fold.
        if [.exerciseMain, .exerciseEdit, .exerciseResources].contains(self) {
            let squat = Exercise.backSquat.fields
            try store.edit(
                "back-squat",
                to: ExerciseFields(
                    name: squat.name,
                    muscles: squat.muscles,
                    equipment: squat.equipment,
                    liftType: squat.liftType,
                    progressionStep: squat.progressionStep,
                    note: "Heels elevated on the wedge. Belt on from 275. Brace before the unrack, not after."
                ))
        }
        if self == .exerciseMain {
            let addresses = [
                "https://www.youtube.com/watch?v=bEv6CCg2BC8", "https://www.instagram.com/reel/Cq7d1Lk2",
                "https://www.strongerbyscience.com/how-to-squat",
            ]
            // A second apart, so their order is the same in every picture.
            for (place, address) in addresses.enumerated() {
                try store.restoreLink(
                    ExerciseLink(
                        id: UUID(),
                        exerciseID: "back-squat",
                        address: address,
                        title: ResourceLink.title(of: address),
                        added: Date(timeIntervalSince1970: 1_787_000_000 + Double(place))
                    ))
            }
        }
        if self == .exerciseResources { try previewedLinks(in: store) }
        if self == .exercisesArchived {
            try store.archive("back-squat", on: .fixture("2026-09-23"))
            try store.archive("hammer-curl", on: .fixture("2026-07-02"))
        }
    }

    /// Resources as the demo draws it (its `links`): three videos, each with its page's title and picture (the demo's
    /// own thumbnails, `LinkPictures`), fetched when added; a second apart, so their order is the same in every
    /// picture. Their lengths are not shown (NEEDS BEN: Apple's previews give none).
    private func previewedLinks(in store: Store) throws {
        let links = [
            (
                "https://youtube.com/watch?v=Dy28eq2PjcM", "How to Back Squat: bar path, depth and bracing",
                LinkPictures.youTube
            ),
            ("https://instagram.com/reel/Cq7d1Lk2", "3 cues for a stronger squat", LinkPictures.instagram),
            ("https://tiktok.com/@liftlab/video/7301", "Squat warm-up in 90 seconds", LinkPictures.tikTok),
        ]
        for (place, (address, title, picture)) in links.enumerated() {
            let added = Date(timeIntervalSince1970: 1_787_000_000 + Double(place))
            try store.restoreLink(
                ExerciseLink(
                    id: UUID(),
                    exerciseID: "back-squat",
                    address: address,
                    title: title,
                    added: added,
                    image: picture,
                    previewFetched: added
                ))
        }
    }

    /// Exercise detail's demo: Back Squat's tile tapped on Progress, its explanation open for What is.
    @MainActor private func openSquat(on progress: ProgressModel) {
        progress.appear()
        guard case .loaded(let page)? = progress.page, let tile = page.lifts.first(where: { $0.id == "back-squat" })
        else { return }
        progress.open(tile)
        if self == .exerciseWhatIs, case .exercise(let detail, nil) = progress.path.last {
            detail.explanationOpen = true
        }
    }
}
