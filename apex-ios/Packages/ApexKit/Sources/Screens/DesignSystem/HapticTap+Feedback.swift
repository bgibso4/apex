import ScreenModels
import SwiftUI

extension HapticTap {
    /// The system tap through SwiftUI, the only place the app names one.
    var feedback: SensoryFeedback {
        switch self {
        case .selection: .selection
        case .light: .impact(weight: .light)
        case .medium: .impact(weight: .medium)
        case .firm: .impact(flexibility: .rigid)
        case .heavy: .impact(weight: .heavy)
        case .success: .success
        }
    }
}
