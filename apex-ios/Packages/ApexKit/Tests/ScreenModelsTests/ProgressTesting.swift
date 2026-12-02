import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// What the Progress tab's tests share: the sample Pillars run of their fixture, squat sessions done in it, and the
/// tab's model and page.
protocol ProgressTesting: SummaryTesting {}

extension ProgressTesting {
    private static var ticks: [ProtocolTick] {
        [
            ProtocolTick(.warmUp, "Jump Rope"), ProtocolTick(.warmUp, "Ankle Protocol"),
            ProtocolTick(.warmUp, "Dynamic Warm-up"), ProtocolTick(.postWorkout, "Hip Mobility"),
            ProtocolTick(.postWorkout, "Dead Hang"),
        ]
    }

    /// The squat session of `week`, done at noon on `iso`, every squat set it plans `pounds` × 5.
    func squat(week: Int, on iso: String, _ pounds: Double, rpe: Int? = nil, ticks: Int = 0) throws {
        fixture.clock.now = try #require(ISO8601DateFormatter().date(from: "\(iso)T12:00:00Z"))
        let session = "lower-strength-squat"
        try done(
            week: week,
            session: session,
            sets: ["back-squat": try every("back-squat", week: week, session: session, lift(pounds, 5))],
            ratings: rpe.map { ["back-squat": $0] } ?? [:],
            ticked: Set(Self.ticks.prefix(ticks))
        )
    }

    func model(_ storage: (any AppStorage)? = nil) -> ProgressModel {
        let model = home(storage).programs.progress()
        // The tab reads when it is first shown.
        model.appear()
        return model
    }

    func page(_ model: ProgressModel) throws -> ProgressPage {
        guard case .loaded(let page)? = model.page else { throw NoPage(page: "\(String(describing: model.page))") }
        return page
    }
}

struct NoPage: Error {
    let page: String
}
