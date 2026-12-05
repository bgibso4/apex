import Foundation
import Store
import Training

/// Bringing the old records over, as the rest of `FailingStorage`: the real store until it is told to fail.
extension FailingStorage {
    func bringOver(from file: URL, zone: TimeZone) throws -> CarryOverReport {
        if failsWrites { throw Failed() }
        if let oldFile { return try oldFile(store) }
        return try store.bringOver(from: file, zone: zone)
    }

    func holdsRecords() throws -> Bool {
        if failsReads { throw Failed() }
        return try store.holdsRecords()
    }
}
