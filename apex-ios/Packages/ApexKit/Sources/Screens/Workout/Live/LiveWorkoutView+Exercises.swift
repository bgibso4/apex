import ScreenModels
import SwiftUI

/// The Exercises part: the cards, a superset's members inside one card.
extension LiveWorkoutView {
    /// The cards in the session's order; a superset's members inside one card, whose heading holds the rest after
    /// a round, or the round it is on (the live demo; issue 152, 8).
    var exercises: some View {
        let rest = model.workout.rest(at: model.moment)
        let left = model.restLeft(at: model.moment)
        return ForEach(groups, id: \.first?.card.id) { group in
            if let place = group.first?.superset {
                let resting = rest.map { rest in group.contains { $0.card.id == rest.exerciseID } } ?? false
                SupersetCardView(
                    restLeft: resting ? left : nil,
                    rounds: model.roundNote(ofSuperset: place),
                    skipRest: model.skipRest
                ) {
                    ForEach(group, id: \.card.id) { item in
                        cardView(item.card, isMember: true)
                    }
                }
            } else if let item = group.first {
                cardView(item.card, isMember: false)
            }
        }
    }

    /// The cards as they are drawn: each exercise on its own, and a superset's members together.
    var groups: [[(card: ExerciseCard, superset: Int?)]] {
        model.cards.reduce(into: []) { groups, item in
            if let place = item.superset, groups.last?.first?.superset == place {
                groups[groups.count - 1].append(item)
            } else {
                groups.append([item])
            }
        }
    }

    /// A card, with its clock (`LiveWorkoutModel.clock(of:at:)`): a member's is its set running alone, the rest
    /// being the superset's heading's.
    func cardView(_ card: ExerciseCard, isMember: Bool) -> some View {
        let id = card.id
        return ExerciseCardView(
            card: card,
            isOpen: model.openExercise == id,
            isMember: isMember,
            clock: model.clock(of: id, at: model.moment),
            actions: ExerciseCardView.Actions(
                open: { model.open(id) },
                close: { model.close(id) },
                tick: { model.tick(id, set: $0) },
                edit: { model.edit(id, set: $0) },
                skipRest: model.skipRest,
                rate: { model.rate(id, rpe: $0) },
                rateUntouched: { model.rateUntouched(id) },
                letGo: { withAnimation(Tokens.Motion.smooth) { model.ratingLetGo(id) } },
                answer: { taken in withAnimation(Tokens.Motion.smooth) { model.answer(id, taken: taken) } },
                undoAnswer: { withAnimation(Tokens.Motion.smooth) { model.undoAnswer(id) } },
                detail: { model.detail(id) },
                note: { model.openNote(id) },
                swap: { model.swapTapped(id) }
            ),
            editing: model.isEditingSets
                ? ExerciseCardView.Editing(
                    canRemove: { model.canRemoveSet(id, $0) },
                    key: { model.setKey(id, $0) },
                    // The row slides out first (its own transition), then the gap closes (the README's locked
                    // moment).
                    remove: { number in
                        withAnimation(Tokens.Motion.setGapClose.delay(Tokens.Motion.Duration.setGapCloseDelay)) {
                            model.removeSet(id, number)
                        }
                    },
                    add: { withAnimation(Tokens.Motion.smooth) { model.addSet(id) } }
                )
                : nil,
            addSet: model.addsSetsAnytime ? { withAnimation(Tokens.Motion.smooth) { model.addSet(id) } } : nil
        )
    }
}
