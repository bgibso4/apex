import SwiftUI

/// A level line across the plot, 0 at the foot and 1 at the top, that glides when its level changes.
nonisolated struct AverageLine: Shape {
    var level: Double

    var animatableData: Double {
        get { level }
        set { level = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let height = rect.height * (1 - level)
        return Path { path in
            path.move(to: CGPoint(x: rect.minX, y: height))
            path.addLine(to: CGPoint(x: rect.maxX, y: height))
        }
    }
}
