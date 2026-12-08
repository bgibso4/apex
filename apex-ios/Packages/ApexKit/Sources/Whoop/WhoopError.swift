/// What went wrong reaching WHOOP. Its cases name no token and no answer's body, so a log of one leaks nothing.
enum WhoopError: Error, Equatable {
    /// The build has no Worker key (`scripts/whoop-worker-key.sh`).
    case notConfigured
    /// No sign-in is kept.
    case notConnected
    /// WHOOP refused the sign-in: he connects again.
    case signedOut
    /// WHOOP refused a refresh token (`invalid_grant`): the sign-in is dead. Never the Worker's own refusal of its
    /// key, which is plain text and leaves the sign-in kept.
    case invalidGrant
    /// Disconnect or Connect came while a refresh waited: what it brought is not kept.
    case superseded
    /// The sign-in page sent him back without a code, or with another sign-in's state.
    case badCallback
    /// An answer other than success, by its status.
    case status(Int)
}
