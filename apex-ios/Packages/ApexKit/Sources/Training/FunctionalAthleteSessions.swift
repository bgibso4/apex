import Core

/// The week of Functional Athlete: every session's warm-up, exercises and conditioning finisher, in the order Ben's
/// definitions write them. Sets, reps, seconds and meters are the program's; none of his weights is here.
extension Program {
    static func functionalAthleteWeek(_ shape: WeekShape) -> [Session] {
        [
            athleteSunday(shape), athleteMonday(shape), athleteTuesday(shape), athleteWednesday(shape),
            athleteThursday(shape), athleteFriday(shape),
        ]
    }

    private static func athleteSunday(_ shape: WeekShape) -> Session {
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
                    .work(.farmersCarry, shape.rounds(.meters(40))),
                    .work(.heavyKBSwings, shape.rounds(.reps(10))),
                ]),
                .single(.accessory(.lyingLegCurl, shape.weeks(.reps(15), sets: 3))),
            ],
            postWorkout: [.finisherBike])
    }

    private static func athleteMonday(_ shape: WeekShape) -> Session {
        Session(
            "Upper Strength · Heavy Pull",
            on: .monday,
            kind: .upper,
            warmUp: [.jumpRope, .shortAnkle, .dynamicWarmUp],
            slots: [
                .single(.accessory(.weightedPullUp, shape.weeks(.reps(8), sets: 3))),
                .single(.mainLift(.benchPress)),
                .single(.mainLift(.barbellRow)),
                .single(.accessory(.facePulls, shape.weeks(.reps(15), sets: 3))),
                .superset([
                    .accessory(.farmersCarry, shape.weeks(.meters(40), sets: 3)),
                    .accessory(.dbCurls, shape.every(.reps(12), sets: 2)),
                ]),
                .single(.work(.coreCircuit, shape.every(.round, sets: 3)).noted("2-3 exercises")),
            ],
            postWorkout: [.finisherSwings])
    }

    private static func athleteTuesday(_ shape: WeekShape) -> Session {
        Session(
            "Run + Movement",
            on: .tuesday,
            kind: .run,
            warmUp: [.jumpRope, .ankleAndMobility],
            slots: [
                .single(.work(.easyRun, shape.run)),
                .single(.work(.bodyweightCossackSquat, shape.every(.reps(6), sets: 2)).eachSide),
                .single(.work(.hipMobilityFlow, shape.every(.seconds(390), sets: 1))),
            ])
    }

    private static func athleteWednesday(_ shape: WeekShape) -> Session {
        Session(
            "Upper Power · Push/Explosive",
            on: .wednesday,
            kind: .upper,
            warmUp: [.jumpRope, .shortAnkle, .dynamicWarmUp],
            slots: [
                .single(.work(.dbHangHighPull, hangHighPull)),
                .single(.mainLift(.overheadPress)),
                .single(.accessory(.inclineDBPress, shape.weeks(.reps(8), sets: 3))),
                .single(.accessory(.lateralRaises, shape.weeks(.reps(10), sets: 3))),
                .superset([
                    .accessory(.tricepPushdown, shape.weeks(.reps(8), sets: 3)),
                    .accessory(.overheadTricepExtension, shape.weeks(.reps(8), sets: 3)),
                ]),
                .superset([
                    .work(
                        .plyoPushUp,
                        shape.weeks(.reps(5), sets: 4, deload: 2, realization: 3, deloadAmount: .reps(3))),
                    .accessory(.latPulldown, shape.weeks(.reps(8), sets: 4, deload: 2)),
                ]),
                .single(.work(.coreCircuit, shape.every(.round, sets: 3)).noted("2-3 exercises")),
            ],
            postWorkout: [.finisherRope])
    }

    private static func athleteThursday(_ shape: WeekShape) -> Session {
        Session(
            "Lower Strength & Development",
            on: .thursday,
            kind: .lower,
            warmUp: [.jumpRope, .fullAnkle, .dynamicWarmUp],
            slots: [
                .single(.mainLift(.zercherSquat)),
                .single(.accessory(.hipThrust, shape.weeks(.reps(12), sets: 3))),
                .single(.accessory(.bulgarianSplitSquat, shape.weeks(.reps(8), sets: 3)).eachSide),
                .single(.mainLift(.romanianDeadlift)),
                .single(.accessory(.closeStanceSmithSquat, shape.weeks(.reps(8), sets: 3))),
            ],
            postWorkout: [.finisherRow])
    }

    private static func athleteFriday(_ shape: WeekShape) -> Session {
        Session(
            "Athletic Lower & Agility",
            on: .friday,
            kind: .lower,
            warmUp: [.jumpRope, .fullAnkle, .dynamicWarmUp, .agilityDrills],
            slots: [
                .single(.work(.boxJump, shape.weeks(.reps(4), sets: 4, deloadAmount: .reps(3)))),
                .single(.work(.landmineExplosiveRow, shape.weeks(.reps(12), sets: 3))),
                .single(.work(.cossackSquat, shape.weeks(.reps(8), sets: 3)).eachSide),
                .single(.accessory(.hipAbduction, shape.weeks(.reps(12), sets: 3))),
                .single(.accessory(.hipAdduction, shape.weeks(.reps(12), sets: 3))),
                .single(.work(.pogoHops, shape.weeks(.reps(15), sets: 3))),
            ])
    }

    /// The DB Hang High Pull is the one exercise whose weeks follow no shape: four of four in Hypertrophy, four of
    /// three in Strength, three of three in both deloads and in Realization.
    private static let hangHighPull: [SetWork] =
        Array(repeating: SetWork(sets: 4, .reps(4)), count: 4) + [SetWork(sets: 3, .reps(3))]
        + Array(repeating: SetWork(sets: 4, .reps(3)), count: 4)
        + Array(repeating: SetWork(sets: 3, .reps(3)), count: 2)
}
