/// A change as Progress writes it: "+11%" a gain, in moss; "−3%" and "0%" in grey, so a planned dip never reads
/// as an alarm (progress-decisions, Locked "Strength comparison": "Drops stay grey").
public nonisolated struct PercentChange: Equatable, Sendable {
    public let text: String
    public let isGain: Bool

    package init(text: String, isGain: Bool) {
        self.text = text
        self.isGain = isGain
    }

    /// `share` of the baseline: 0.1 is "+10%". Rounded to a whole percent first, so "0%" is never a gain.
    package init(_ share: Double) {
        let percent = Int((share * 100).rounded())
        self.init(text: "\(percent > 0 ? "+" : percent < 0 ? "−" : "")\(abs(percent))%", isGain: percent > 0)
    }
}
