import Core

/// The week of Pillars and of Pillars Hypertrophy: every session's warm-up, exercises and conditioning finisher,
/// in the order Ben's definitions write them. Sets, reps, seconds and meters are the program's; none of his
/// weights is here. Two written exceptions to his definitions, on purpose (Ben, 2026-12-01, 6a: "We can just
/// correct the program"): Trap Bar Squat to Box Jump is three reps "then 1 box jump", where they say one rep; and
/// the Copenhagen Plank is one timed set of a minute, "switch sides at 0:30", where they say 30 s a side (issue
/// 152, 6c). A script that compares these sessions with his definitions expects those two differences, and the
/// box jump's alone in Functional Athlete, which has no Copenhagen Plank. A round of the Core Circuit (`SetWork.Amount.round`) is his "1 rep" of it (6b).
extension Program {
    /// `hipFlexorCurl`: Pillars Hypertrophy adds it to Thursday.
    static func pillarsWeek(_ shape: WeekShape, hipFlexorCurl: Bool) -> [Session] {
        [
            pillarsSunday(shape), pillarsMonday(shape), pillarsTuesday(shape), pillarsWednesday(shape),
            pillarsThursday(shape, hipFlexorCurl: hipFlexorCurl), pillarsFriday(shape),
        ]
    }

    private static func pillarsSunday(_ shape: WeekShape) -> Session {
        Session(
            "Athletic Power & Conditioning",
            on: .sunday,
            kind: .fullBody,
            warmUp: [.jumpRope, .fullAnkle, .dynamicWarmUp],
            slots: [
                .single(.mainLift(.backSquat)),
                .single(.work(.trapBarSquatToBoxJump, shape.weeks(.reps(3), sets: 4)).noted("then 1 box jump")),
                .superset([
                    .work(.skiErgIntervals, shape.rounds(.meters(250))),
                    .work(.farmersCarry, shape.rounds(.meters(60))),
                    .work(.heavyKBSwings, shape.rounds(.reps(10))),
                    .work(.sprints, shape.rounds(.meters(80))),
                ]),
                .single(.accessory(.lyingLegCurl, shape.weeks(.reps(15), sets: 3))),
                .single(.work(.coreCircuit, shape.every(.round, sets: 3)).noted("2-3 exercises")),
            ])
    }

    private static func pillarsMonday(_ shape: WeekShape) -> Session {
        Session(
            "Upper Strength · Heavy Pull",
            on: .monday,
            kind: .upper,
            warmUp: [.jumpRope, .shortAnkle, .dynamicWarmUp],
            slots: [
                .single(.accessory(.weightedPullUp, shape.weeks(.reps(8), sets: 3))),
                .single(.mainLift(.inclineBenchPress)),
                .single(.mainLift(.barbellRow)),
                .single(.accessory(.dips, shape.weeks(.reps(8), sets: 3))),
                .single(.accessory(.facePulls, shape.weeks(.reps(15), sets: 3))),
                .superset([
                    .accessory(.tricepPushdown, shape.weeks(.reps(8), sets: 3)),
                    .accessory(.overheadTricepExtension, shape.weeks(.reps(8), sets: 3)),
                ]),
                .single(.work(.coreCircuit, shape.every(.round, sets: 3)).noted("2-3 exercises")),
            ],
            postWorkout: [.finisherSwings])
    }

    private static func pillarsTuesday(_ shape: WeekShape) -> Session {
        Session(
            "Run + Hips",
            on: .tuesday,
            kind: .run,
            warmUp: [.jumpRope, .shortAnkle],
            slots: [
                .single(.work(.easyRun, shape.run)),
                .superset([
                    // The second written exception: a minute, switching sides halfway (issue 152).
                    .work(.copenhagenPlank, shape.weeks(.seconds(60), sets: 3)).noted("switch sides at 0:30"),
                    .work(.stepOutSquat, shape.weeks(.reps(8), sets: 3)).eachSide,
                ]),
                .single(.work(.hipIRLiftOff, shape.every(.reps(8), sets: 2)).eachSide),
                .single(.work(.hipMobilityFlow, shape.every(.seconds(390), sets: 1))),
            ])
    }

    private static func pillarsWednesday(_ shape: WeekShape) -> Session {
        Session(
            "Upper Power · Push/Explosive",
            on: .wednesday,
            kind: .upper,
            warmUp: [.jumpRope, .shortAnkle, .dynamicWarmUp],
            slots: [
                .single(.work(.snatchGripHighPull, shape.weeks(.reps(4), sets: 4))),
                .single(.mainLift(.overheadPress)),
                .superset([
                    .work(.plyoPushUp, shape.weeks(.reps(5), sets: 4, deload: 2, realization: 3)),
                    .accessory(.latPulldown, shape.weeks(.reps(8), sets: 4, deload: 2, realization: 3)),
                ]),
                .single(.accessory(.hammerRow, shape.weeks(.reps(10), sets: 3)).eachSide),
                .single(.accessory(.lateralRaises, shape.weeks(.reps(10), sets: 3))),
                .superset([
                    .accessory(.farmersCarry, shape.weeks(.meters(60), sets: 3)),
                    .accessory(.dbCurls, shape.weeks(.reps(12), sets: 3)),
                ]),
                .single(.work(.coreCircuit, shape.every(.round, sets: 3)).noted("2-3 exercises")),
            ],
            postWorkout: [.finisherRope])
    }

    private static func pillarsThursday(_ shape: WeekShape, hipFlexorCurl: Bool) -> Session {
        let curl: [ExerciseSlot<SessionExercise>] =
            hipFlexorCurl ? [.single(.accessory(.hipFlexorCurl, shape.weeks(.reps(10), sets: 3)))] : []
        return Session(
            "Lower Strength & Development",
            on: .thursday,
            kind: .lower,
            warmUp: [.jumpRope, .fullAnkle, .dynamicWarmUp],
            slots: [
                .single(.mainLift(.zercherSquat)),
                .single(.accessory(.hipThrust, shape.weeks(.reps(12), sets: 3))),
            ] + curl + [
                .single(.accessory(.bulgarianSplitSquat, shape.weeks(.reps(8), sets: 3)).eachSide),
                .single(.mainLift(.romanianDeadlift)),
                .single(.accessory(.closeStanceSmithSquat, shape.weeks(.reps(8), sets: 3))),
                .single(.accessory(.standingCalfRaises, shape.weeks(.reps(12), sets: 3))),
            ],
            postWorkout: [.finisherRow])
    }

    private static func pillarsFriday(_ shape: WeekShape) -> Session {
        Session(
            "Athletic Lower & Agility",
            on: .friday,
            kind: .lower,
            warmUp: [.jumpRope, .fullAnkle, .dynamicWarmUp, .agilityDrills],
            slots: [
                .single(.work(.oneFootLateralBoxJump, shape.weeks(.reps(3), sets: 4, deloadAmount: .reps(2))).eachSide),
                .superset([
                    .work(.landmineExplosiveRow, shape.weeks(.reps(12), sets: 3)),
                    .work(.landmineRotation, shape.every(.reps(8), sets: 2)).eachSide,
                ]),
                .single(.work(.cossackSquat, shape.weeks(.reps(8), sets: 3)).eachSide),
                .single(.accessory(.hipAbduction, shape.weeks(.reps(12), sets: 3))),
                .single(.accessory(.hipAdduction, shape.weeks(.reps(12), sets: 3))),
                .single(.work(.pogoHops, shape.weeks(.reps(15), sets: 3))),
            ])
    }
}
