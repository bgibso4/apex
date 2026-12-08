/// What went wrong reaching WHOOP. Its cases name no token and no answer's body, so a log of one leaks nothing.
enum WhoopError: Error, Equatable {
    /// The build has no Worker key (`Secrets.local.xcconfig`).
    case notConfigured
    /// No sign-in is kept.
    case notConnected
    /// WHOOP refused the sign-in: he connects again.
    case signedOut
    /// The sign-in page sent him back without a code, or with another sign-in's state.
    case badCallback
    /// An answer other than success, by its status.
    case status(Int)
}
