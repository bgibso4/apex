/// A run's time as typed on the number pad, the digits filling from the right (run-decisions turn 12, the live
/// workout's 123 mode): the last two are seconds, the two before them minutes, the rest hours. "3200" is 32:00,
/// "10530" is 1:05:30. `SetEditor`'s typing reads minutes and seconds only; a run can take hours.
nonisolated enum RunTimeDigits {
    /// Up to 99:59:59.
    /// The most digits a time has: "99:59:59" less its colons.
    static let most = 6

    /// The seconds `digits` say; nil for no time, a seconds part of 60 or more, or minutes of 60 or more beside
    /// hours. With no hours, minutes may pass 59: "6000" is an hour.
    static func seconds(_ digits: String) -> Int? {
        guard digits.count <= most, digits.allSatisfy({ $0.isASCII && $0.isNumber }), let number = Int(digits)
        else { return nil }
        let (hours, rest) = number.quotientAndRemainder(dividingBy: 10_000)
        let (minutes, seconds) = rest.quotientAndRemainder(dividingBy: 100)
        guard seconds < 60, hours == 0 || minutes < 60 else { return nil }
        let total = hours * 3_600 + minutes * 60 + seconds
        return total > 0 ? total : nil
    }

    /// The digits that type `seconds`: 1920 is "3200".
    static func digits(_ seconds: Int) -> String {
        let (hours, rest) = seconds.quotientAndRemainder(dividingBy: 3_600)
        let (minutes, secs) = rest.quotientAndRemainder(dividingBy: 60)
        return String(hours * 10_000 + minutes * 100 + secs)
    }
}
