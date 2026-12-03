import SwiftUI

extension EnvironmentValues {
    /// Whether a field takes focus by itself as it appears (a sheet's field with the keyboard up at once). The
    /// picture host sets it false: a field with real focus draws the caret, which blinks, so its picture differed
    /// with the moment it was taken (exercise.setMax, 2026-12-03). A field that opens focused draws its focused look
    /// from what it shows, never from real focus alone, so its picture still has that look.
    @Entry public var takesFocusOnAppear = true
}
