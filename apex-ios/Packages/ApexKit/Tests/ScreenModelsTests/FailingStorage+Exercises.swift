import Core
import Foundation
import Store
import Training

/// All exercises', Exercise detail's and the est. 1RMs' calls, as the rest of `FailingStorage`: the real store until
/// it is told to fail. In a file of its own to keep the class under lint's 250 lines.
extension FailingStorage {
    func exercises() throws -> StoredExercises {
        if failsReads { throw Failed() }
        return try store.exercises()
    }

    func add(_ exercise: ExerciseFields) throws -> Exercise.ID {
        if failsWrites { throw Failed() }
        return try store.add(exercise)
    }

    func archive(_ id: Exercise.ID, on day: Day) throws {
        if failsWrites { throw Failed() }
        try store.archive(id, on: day)
    }

    func unarchive(_ id: Exercise.ID) throws {
        if failsWrites { throw Failed() }
        try store.unarchive(id)
    }

    func edit(_ id: Exercise.ID, to fields: ExerciseFields) throws {
        if failsWrites { throw Failed() }
        try store.edit(id, to: fields)
    }

    func links(of id: Exercise.ID) throws -> [ExerciseLink] {
        if failsReads { throw Failed() }
        return try store.links(of: id)
    }

    func addLink(to id: Exercise.ID, address: String, title: String) throws -> UUID {
        if failsWrites { throw Failed() }
        return try store.addLink(to: id, address: address, title: title)
    }

    func keepPreview(_ preview: LinkPreview, of id: UUID, at address: String, replacingTitle madeTitle: String)
        throws
    {
        if failsWrites { throw Failed() }
        try store.keepPreview(preview, of: id, at: address, replacingTitle: madeTitle)
    }

    func editLink(_ id: UUID, address: String, title: String) throws {
        if failsWrites { throw Failed() }
        try store.editLink(id, address: address, title: title)
    }

    func removeLink(_ id: UUID) throws {
        if failsWrites { throw Failed() }
        try store.removeLink(id)
    }

    func restoreLink(_ link: ExerciseLink) throws {
        if failsWrites { throw Failed() }
        try store.restoreLink(link)
    }

    func statedMax(of liftID: Exercise.ID) throws -> StatedMax? {
        if failsReads { throw Failed() }
        return try store.statedMax(of: liftID)
    }

    func setEstimatedMax(_ pounds: Double, kilograms: Double?, for liftID: Exercise.ID) throws {
        if failsWrites { throw Failed() }
        try store.setEstimatedMax(pounds, kilograms: kilograms, for: liftID)
    }

    func hasSeenLinkHint() throws -> Bool {
        if failsReads { throw Failed() }
        return try store.hasSeenLinkHint()
    }

    func seeLinkHint() throws {
        if failsWrites { throw Failed() }
        try store.seeLinkHint()
    }
}
