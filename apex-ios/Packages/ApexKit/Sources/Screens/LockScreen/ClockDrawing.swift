import Foundation

/// How the card's clocks are drawn: by the phone, running while the app sleeps (the lock screen), or at one moment
/// (a picture).
enum ClockDrawing: Sendable {
    case live
    case frozen(moment: Date)
}
