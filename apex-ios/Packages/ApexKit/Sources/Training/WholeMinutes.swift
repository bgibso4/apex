import Foundation

/// A length of time in whole minutes, as every card and line writes one: rounded, and at least 1 (the live demo's
/// `Math.max(1, Math.round(clock / 60))`). A workout's length and a run's time.
public enum WholeMinutes {
    public static func of(_ seconds: TimeInterval) -> Int {
        max(1, Int((seconds / 60).rounded()))
    }
}
