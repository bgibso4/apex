import Core
import Foundation

/// The old runs' est. 1RMs (`programs.one_rm_values`), for this build's main lifts.
extension Fitting {
    /// Each main lift's est. 1RM: the latest run's that has one.
    /// `texts`: each started run's `one_rm_values`, oldest first.
    mutating func maxes(of texts: [String]) -> [Exercise.ID: Double] {
        let mainLifts = Program.mainLiftIDs(of: programs)
        var maxes: [Exercise.ID: Double] = [:]
        for text in texts {
            // try?: a value the old app could not have written is counted, and its reason is the text itself.
            guard let values = try? JSONDecoder().decode([String: Double].self, from: Data(text.utf8)) else {
                drop(.maxNotHere)
                continue
            }
            for (oldID, pounds) in values.sorted(by: { $0.key < $1.key }) {
                guard let id = OldIDs.exercises[oldID], mainLifts.contains(id), pounds > 0, pounds < Self.poundsLimit
                else {
                    drop(.maxNotHere)
                    continue
                }
                maxes[id] = pounds
            }
        }
        return maxes
    }
}
