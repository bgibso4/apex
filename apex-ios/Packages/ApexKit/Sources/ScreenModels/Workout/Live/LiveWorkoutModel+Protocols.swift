import Training

// The Warm-up and Post-workout tabs: a protocol's row, its tick and its steps opened in place (APEX README,
// "Warm-up and Post-workout tabs").
extension LiveWorkoutModel {
    /// The protocols of a part, each with whether it is ticked, its steps and whether they are open.
    public func protocols(of part: WorkoutPart) -> [ProtocolRow] {
        let list =
            switch part {
            case .warmUp: session.warmUp
            case .postWorkout: session.postWorkout
            case .exercises: [TrainingProtocol]()
            }
        return list.map { item in
            let words = [item.detail, item.minutes.map { "\($0) min" }].compactMap(\.self)
            let key = ProtocolTick(stored(part), item.name)
            return ProtocolRow(
                name: item.name,
                // "5 exercises · 5 min", as the demo's rows: what it is made of, then how long.
                line: words.isEmpty ? nil : words.joined(separator: " · "),
                isTicked: record.ticked.contains(key),
                steps: item.steps.enumerated().map { index, step in
                    ProtocolStep(number: index + 1, movement: step.movement, dose: step.dose)
                },
                isOpen: openProtocols.contains(key)
            )
        }
    }

    /// A tap on a protocol's name: opens its steps in place, or closes them. A protocol with one step has nothing to
    /// open. Opening ticks nothing.
    public func toggleSteps(of name: String, in part: WorkoutPart) {
        guard protocols(of: part).first(where: { $0.name == name })?.canOpen == true else { return }
        let key = ProtocolTick(stored(part), name)
        if openProtocols.remove(key) == nil { openProtocols.insert(key) }
    }

    /// The part a protocol's tick is stored under.
    private func stored(_ part: WorkoutPart) -> ProtocolPart {
        part == .postWorkout ? .postWorkout : .warmUp
    }

    /// A protocol's tick. Optional: it never blocks Continue or Finish workout's colour (workout-notes).
    public func tick(protocol name: String, of part: WorkoutPart) {
        let tick = ProtocolTick(stored(part), name)
        if record.ticked.contains(tick) {
            write("Could not take the tick back") { try storage.untick(tick) }
        } else {
            if write("Could not tick \(name)", { try storage.tick(tick, at: now(), in: zone()) }) {
                felt(.protocolTicked)
            }
        }
    }
}
