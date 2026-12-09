import Foundation
import Testing

/// A switch's lit capsule slides the same wherever the switch is drawn (Ben on the phone, 2026-12-08: Exercise
/// detail's chips "much slower" than Progress's). With an `.animation(_:value:)` on the track, the capsule slid
/// only when the caller's change was itself animated (Progress's chips, inside `chart-range`); set plainly
/// (Exercise detail's chips, Settings' units, the live workout's parts) it crossed about twice as slowly. The
/// switch now moves its own copy of the selection inside `withAnimation(segment-slide)`. A slide cannot be watched
/// on the Mac, so this holds the line from the source; the timings were measured on the simulator.
struct SegmentSwitchSlidesItselfTests {
    /// `Packages/ApexKit/Sources/Screens/DesignSystem/SegmentSwitch.swift`, three folders up from this file.
    private static let file = (1...3)
        .reduce(URL(filePath: #filePath)) { url, _ in url.deletingLastPathComponent() }
        .appending(path: "Sources/Screens/DesignSystem/SegmentSwitch.swift")

    /// The source's code, its comments left out.
    private static func code() throws -> String {
        try String(contentsOf: file, encoding: .utf8)
            .split(separator: "\n", omittingEmptySubsequences: false)
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
            .joined(separator: "\n")
    }

    @Test func theSwitchMovesItsOwnCopyInsideItsOwnAnimation() throws {
        let code = try Self.code()
        #expect(code.contains("withAnimation(Tokens.Motion.segmentSlide) { shown = chosen }"))
        #expect(code.contains("segment.value == shown"), "the capsule and the labels follow the switch's own copy")
    }

    @Test func noAnimationOnTheTrackDependsOnTheCallersChange() throws {
        #expect(!(try Self.code()).contains(".animation("), "an implicit animation slid only for an animated caller")
    }
}
