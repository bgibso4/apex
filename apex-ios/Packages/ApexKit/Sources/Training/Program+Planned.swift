extension Program {
    /// What week `number` of the program asks in `session`: its slots in order, each exercise with that week's
    /// sets and amount. Nothing for a number that is no week's. An exercise with no work for the week (a main lift
    /// the program does not list, a list of weeks that stops short) is left out, never guessed.
    public func planned(_ session: Session, inWeek number: Int) -> [ExerciseSlot<PlannedExercise>] {
        guard let blockIndex = blockIndex(ofWeek: number) else { return [] }
        let block = blocks[blockIndex]
        let week = block.weeks[number - weeks(ofBlock: blockIndex).lowerBound]
        return session.slots.compactMap { slot in
            slot.compactMap { planned($0, inWeek: number, week, of: block) }
        }
    }

    /// Every accessory week `number` plans, once each, in the order of the week's sessions, with its first
    /// session's sets and amount (Progression's Accessories sheet). Nothing for a number that is no week's.
    public func accessories(inWeek number: Int) -> [PlannedExercise] {
        guard let blockIndex = blockIndex(ofWeek: number) else { return [] }
        let block = blocks[blockIndex]
        let week = block.weeks[number - weeks(ofBlock: blockIndex).lowerBound]
        var seen = Set<Exercise.ID>()
        return sessionsInOrder.flatMap(\.exercises).filter(\.isAccessory).compactMap { item in
            guard !seen.contains(item.exercise.id), let work = planned(item, inWeek: number, week, of: block) else {
                return nil
            }
            seen.insert(item.exercise.id)
            return work
        }
    }

    /// How many accessories week `number` plans: the length of `accessories(inWeek:)`, which Progression's
    /// Accessories row says over the sheet it opens. A program whose sessions name no accessory (the mock's sample
    /// programs, whose demos draw no sessions to count from) says its stated count for every week.
    public func accessoryCount(inWeek number: Int) -> Int {
        let named = sessions.contains { $0.exercises.contains(where: \.isAccessory) }
        return named ? accessories(inWeek: number).count : accessoryCount
    }

    private func planned(_ item: SessionExercise, inWeek number: Int, _ week: Week, of block: Block) -> PlannedExercise?
    {
        switch item.plan {
        case .mainLift:
            guard
                let lift = mainLifts.first(where: { $0.lift == item.exercise }), lift.weeks.indices.contains(number - 1)
            else { return nil }
            switch lift.weeks[number - 1] {
            case .sets(let sets, let reps, let percent):
                return PlannedExercise(
                    exercise: item.exercise,
                    sets: sets,
                    amount: .reps(reps),
                    percent: percent,
                    rpeCap: week.mainLiftRPE
                )
            case .test:
                return PlannedExercise(exercise: item.exercise, sets: 1, amount: .reps(1), isHeavySingle: true)
            }
        case .weeks(let weeks, let isAccessory):
            guard weeks.indices.contains(number - 1) else { return nil }
            let work = weeks[number - 1]
            // A deload states no RPE for its accessories: they drop a set and go lighter (Ben's definitions).
            let cap = isAccessory && !week.isDeload ? block.rpeCap : nil
            return PlannedExercise(
                exercise: item.exercise,
                sets: work.sets,
                amount: work.amount,
                rpeCap: cap,
                note: item.note,
                perSide: item.perSide
            )
        }
    }
}
