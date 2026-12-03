import OSLog
import Training

extension UnitsStorage {
    /// The Weight and Distance settings as `Measures`, for a screen that shows weights beside what it reads. A read
    /// that fails gives the standard units, logged: the weights are still shown, in pounds, as the Accessories
    /// sheet has done since it was built.
    func readMeasures(logger: Logger) -> Measures {
        do {
            return Measures(try units())
        } catch {
            logger.error("The units could not be read: \(error, privacy: .public)")
            return .standard
        }
    }
}
