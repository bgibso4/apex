/// A scale of whole steps on a track (Home's check-in: 0 to 10): which step a tap or a drag at a place on the track
/// is, and where a step sits on it. The track's whole width runs from the lower end to the upper; a place beyond it
/// is held to its end. Design: the Home demo's check-in (`painPct`, `setPain`: `Math.round(clamp((x - left) / width)
/// * 10)`).
package enum ScaleTap {
    /// The step at `place` points from the track's leading edge, on a track `width` points wide. Nil while the track has
    /// no width (not laid out yet).
    package static func value(at place: Double, width: Double, in scale: ClosedRange<Int>) -> Int? {
        guard width > 0 else { return nil }
        let share = min(1, max(0, place / width))
        return scale.lowerBound + Int((share * Double(scale.upperBound - scale.lowerBound)).rounded())
    }

    /// How far along the track `value` sits, from 0 at the lower end to 1 at the upper.
    package static func share(of value: Int, in scale: ClosedRange<Int>) -> Double {
        Double(value - scale.lowerBound) / Double(scale.upperBound - scale.lowerBound)
    }
}
