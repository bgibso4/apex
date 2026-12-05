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
///
/// Measured here on 2026-11-29 (issue 104, pull request 105): the rest is never reached. Each of the journey's nine
/// waits held on its first check in all 36 runs logged in CI, 18 at 1 s and 18 at 0.1 s, so the two give the same
/// times: 16 to 22 s against 15 to 24 s in CI's gate, and a median of 7.1 s for both over 20 runs on Ben's Mac. CI's
/// spread is the app's launch, 8 to 36 s. With no wait that rests, no shorter value has been shown to be steady or
/// to save anything, so this stays at 1 s.
private let checkPause: TimeInterval = 1

/// True once `predicate` holds for `object`, in a check that started within `timeout` seconds of the call.
///
/// XCTest's own waits first check about 1 s after they start, even when the element is already there, and a check
/// still running at the deadline counts as a timeout whatever it read. This checks right away and then again and
/// again; the deadline decides whether another check starts, not whether a started one counts. A wait can so run
/// over `timeout` by one check.
private func holds(_ predicate: NSPredicate, for object: Any, within timeout: TimeInterval) -> Bool {
    let deadline = Date.now.addingTimeInterval(timeout)
    repeat {
        if predicate.evaluate(with: object) { return true }
        RunLoop.current.run(until: Date.now.addingTimeInterval(checkPause))
    } while Date.now < deadline
    return false
}

extension XCUIElement {
    /// True once the element stands still: its frame the same, and not empty, on two reads 0.1 s apart. A
    /// keyboard coming up exists from its first frame, and a key tapped while it moves is dropped. The waits'
    /// one-second rest (`holds`) is for a check that holds; this one is expected to need a few reads.
    func rests(within timeout: TimeInterval) -> Bool {
        let deadline = Date.now.addingTimeInterval(timeout)
        var last = CGRect.null
        repeat {
            let frame = frame
            if frame == last, !frame.isEmpty { return true }
            last = frame
            RunLoop.current.run(until: Date.now.addingTimeInterval(0.1))
        } while Date.now < deadline
        return false
    }
}
