import XCTest

extension XCUIElement {
    /// True once `format` holds for this element, within `timeout` seconds of the call (see `holds`).
    func satisfies(_ format: String, within timeout: TimeInterval) -> Bool {
        holds(NSPredicate(format: format), for: self, within: timeout)
    }

    /// `waitForExistence`, without its idle first second.
    func appears(within timeout: TimeInterval) -> Bool {
        satisfies("exists == true", within: timeout)
    }

    /// `waitForNonExistence`, without its idle first second.
    func disappears(within timeout: TimeInterval) -> Bool {
        satisfies("exists == false", within: timeout)
    }
}

/// How long a wait rests between two checks. Filing-cabinet measured this: at 0.1 s a wait returned in the middle
/// of a transition and the next step ran into it.
private let checkPause: TimeInterval =
    ProcessInfo.processInfo.environment["CHECK_PAUSE"].flatMap(TimeInterval.init) ?? 1  // MEASUREMENT ONLY (issue 104)

/// MEASUREMENT ONLY (issue 104), never merged. One line in the file `WAIT_LOG` names: the clock, the pause, `text`.
func measurementLog(_ text: String) {
    guard let path = ProcessInfo.processInfo.environment["WAIT_LOG"] else { return }
    if !FileManager.default.fileExists(atPath: path) { FileManager.default.createFile(atPath: path, contents: nil) }
    guard let handle = FileHandle(forWritingAtPath: path) else { return }
    handle.seekToEndOfFile()
    handle.write(Data(String(format: "%.3f\t%@\t%@\n", Date.now.timeIntervalSince1970, "\(checkPause)", text).utf8))
    handle.closeFile()
}

/// True once `predicate` holds for `object`, in a check that started within `timeout` seconds of the call.
///
/// XCTest's own waits first check about 1 s after they start, even when the element is already there, and a check
/// still running at the deadline counts as a timeout whatever it read. This checks right away and then again and
/// again; the deadline decides whether another check starts, not whether a started one counts. A wait can so run
/// over `timeout` by one check.
private func holds(_ predicate: NSPredicate, for object: Any, within timeout: TimeInterval) -> Bool {
    let start = Date.now
    var checks = 0
    func log(_ answer: Bool) {
        let seconds = String(format: "%.3f", Date.now.timeIntervalSince(start))
        measurementLog("wait\t\(predicate.predicateFormat)\tchecks \(checks)\ttook \(seconds)\t\(answer)")
    }
    let deadline = Date.now.addingTimeInterval(timeout)
    repeat {
        checks += 1
        if predicate.evaluate(with: object) {
            log(true)
            return true
        }
        RunLoop.current.run(until: Date.now.addingTimeInterval(checkPause))
    } while Date.now < deadline
    log(false)
    return false
}
