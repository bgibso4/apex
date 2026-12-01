/// One of Apple's system taps, by its meaning (Human Interface Guidelines, *Playing haptics*). The screens play each
/// through SwiftUI's `sensoryFeedback`: no framework of our own, so no gateway (live workout decision 2). The live
/// workout plays Ben's picks (`WorkoutMoment.tap`); the device lab tries the others.
public nonisolated enum HapticTap: Sendable, Equatable {
    /// The faint click of a picker moving one step.
    case selection
    case light
    // periphery:ignore - tried in the device lab (Debug builds), picked for no moment of the app yet
    case medium
    /// A rigid impact: one firm tap, the design's word for a rest at zero.
    case firm
    // periphery:ignore - tried in the device lab (Debug builds), picked for no moment of the app yet
    case heavy
    case success
}
