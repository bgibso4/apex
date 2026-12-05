import Core
import Foundation

/// What All exercises and Exercise detail need from storage: the exercises Ben added, edited and archived, in one
/// read, an exercise's links, and the writes of New exercise, Edit exercise, Archive, Unarchive and Resources. The contract is the domain's: the app's database implements it.
public protocol ExercisesStorage {
    func exercises() throws -> StoredExercises

    /// Keeps `exercise` under a new id, which it returns. Throws, writing nothing, for a name of only spaces or a
    /// progression step other than 2.5, 5 or 10.
    @discardableResult
    func add(_ exercise: ExerciseFields) throws -> Exercise.ID

    /// Archives the exercise `id` on `day`. Archiving one already archived changes nothing.
    func archive(_ id: Exercise.ID, on day: Day) throws

    /// Brings the exercise `id` back. One not archived changes nothing.
    func unarchive(_ id: Exercise.ID) throws

    /// Keeps `fields` as the exercise `id`: an added one's own row is changed, a built-in's edit replaced whole. The
    /// store knows no built-in, so an id that is no added exercise is kept as a built-in's edit: callers pass only
    /// an id the catalog holds (Exercise detail's own).
    /// Throws, writing nothing, for a name of only spaces or a step other than 2.5, 5, 10 or 15.
    func edit(_ id: Exercise.ID, to fields: ExerciseFields) throws

    /// The links kept with the exercise `id`, in the order they were added.
    func links(of id: Exercise.ID) throws -> [ExerciseLink]

    /// Keeps a link with the exercise `id`, its title trimmed, and gives its id (for its preview).
    @discardableResult
    func addLink(to id: Exercise.ID, address: String, title: String) throws -> UUID

    /// Changes the link `id`'s address and title, keeping its place. Another address lets its preview go.
    func editLink(_ id: UUID, address: String, title: String) throws

    /// Keeps the preview fetched for the link `id` while its address is still `address`: its picture, and its
    /// title in place of `madeTitle` while the link's is still that one (never one Ben edited). A link removed or
    /// given another address since keeps nothing.
    func keepPreview(_ preview: LinkPreview, of id: UUID, at address: String, replacingTitle madeTitle: String)
        throws

    func removeLink(_ id: UUID) throws

    /// Puts a removed link back as it was, in its place (Remove's Undo).
    func restoreLink(_ link: ExerciseLink) throws

    /// A lift's est. 1RM as Ben last stated it, with when (`StatedMax`). Nil when he has stated none.
    func statedMax(of liftID: Exercise.ID) throws -> StatedMax?

    /// States a lift's est. 1RM, in pounds (Set est. 1RM), with the number as typed when it was typed in kilograms
    /// (`StatedMax.kilograms`); stated with none, it holds none. Above nothing and under 10,000 lb.
    func setEstimatedMax(_ pounds: Double, kilograms: Double?, for liftID: Exercise.ID) throws

    /// Resources' one-time line ("Press and hold a link to edit or remove it.") has gone for good.
    func hasSeenLinkHint() throws -> Bool

    /// Keeps that the line has gone. Seen again, nothing changes.
    func seeLinkHint() throws
}

extension ExercisesStorage {
    /// States a lift's est. 1RM typed in pounds: it holds no kilograms.
    public func setEstimatedMax(_ pounds: Double, for liftID: Exercise.ID) throws {
        try setEstimatedMax(pounds, kilograms: nil, for: liftID)
    }
}
