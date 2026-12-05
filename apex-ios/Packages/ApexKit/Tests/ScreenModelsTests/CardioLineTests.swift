import Core
import ScreenModels
import Testing
import Training

/// One run in words, as History, Calendar and Session detail draw it: "Run · 3.1 mi · 28 min".
struct CardioLineTests {
    private static let miles = Measures(Units(weight: .pounds, distance: .miles))
    private static let kilometers = Measures(Units(weight: .kilograms, distance: .kilometers))

    private static func run(meters: Double = 5_000, seconds: Int) throws -> LoggedRun {
        LoggedRun(day: try #require(Day(iso: "2026-08-16")), meters: meters, seconds: seconds)
    }

    @Test func aRunIsItsKindDistanceAndMinutes() throws {
        let line = CardioLine(try Self.run(seconds: 28 * 60), measures: Self.miles)
        #expect(line.kind == "Run")
        #expect(line.detail == "3.1 mi · 28 min")
    }

    /// The distance follows the Distance setting, as `Measures` writes it ("5 km", its ".0" dropped).
    @Test func theDistanceFollowsTheSetting() throws {
        #expect(CardioLine(try Self.run(seconds: 28 * 60), measures: Self.kilometers).detail == "5.0 km · 28 min")
    }

    @Test func aRunUnderAMinuteIsOneMinute() throws {
        #expect(CardioLine(try Self.run(seconds: 29), measures: Self.miles).detail == "3.1 mi · 1 min")
    }

    /// Rounded, a half going up, as a workout's minutes are (`WorkoutRecord.minutes`).
    @Test func minutesAreRoundedHalfUp() throws {
        #expect(CardioLine(try Self.run(seconds: 28 * 60 + 30), measures: Self.miles).detail == "3.1 mi · 29 min")
        #expect(CardioLine(try Self.run(seconds: 28 * 60 + 29), measures: Self.miles).detail == "3.1 mi · 28 min")
    }
}
