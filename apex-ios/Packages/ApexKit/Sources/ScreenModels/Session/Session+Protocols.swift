import Training

nonisolated extension Program.Session {
    /// The session's protocols of `part`, in its order.
    func protocols(_ part: ProtocolPart) -> [TrainingProtocol] {
        switch part {
        case .warmUp: warmUp
        case .postWorkout: postWorkout
        }
    }
}
